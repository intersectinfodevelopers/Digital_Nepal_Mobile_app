import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/db_constants.dart';
import '../../../core/error/failures.dart';
import '../../../core/session/session_manager.dart';
import '../../dto/api_dtos.dart';
import '../../models/citizen_models.dart';
import '../../models/user_account.dart';
import '../../models/ward_analytics.dart';
import '../../models/workflow_models.dart';
import '../local/citizen_writer.dart';
import '../local/seed_loader.dart';
import 'mock/eligibility_service.dart';
import 'mock/rule_engine.dart';
import 'remote_api.dart';

/// DEFAULT [RemoteApi] binding — a faithful stand-in for the Spring backend,
/// backed by the on-device SQLite plus the seeded Kathmandu pilot dataset.
///
/// It reproduces the business behaviour that matters to the UI: edits become
/// PENDING_APPROVAL proposals, `submitBatch` is idempotent on the client
/// batch UUID, ID cards require an eligible result, duplicates are rejected,
/// and every Nth synced record raises a synthetic version conflict so the
/// resolution screen is demonstrable ([AppConstants.mockConflictEvery]).
class MockRemoteApi implements RemoteApi {
  MockRemoteApi({
    required SessionManager session,
    AppDatabase? database,
    SeedLoader? seedLoader,
    EligibilityService? eligibility,
    CitizenWriter writer = const CitizenWriter(),
  })  : _session = session,
        _database = database ?? AppDatabase.instance,
        _seed = seedLoader ?? SeedLoader(),
        _eligibility = eligibility ?? const EligibilityService(),
        _writer = writer;

  final SessionManager _session;
  final AppDatabase _database;
  final SeedLoader _seed;
  final EligibilityService _eligibility;
  final CitizenWriter _writer;
  final Random _random = Random();

  Future<Database> _ready() async {
    await _seed.ensureSeeded();
    await _latency();
    return _database.db;
  }

  Future<void> _latency() => Future<void>.delayed(Duration(
      milliseconds: AppConstants.mockLatencyMinMs +
          _random.nextInt(
              AppConstants.mockLatencyMaxMs - AppConstants.mockLatencyMinMs)));

  UserAccount get _user {
    final user = _session.currentUser;
    if (user == null) throw const AuthSessionExpiredFailure();
    return user;
  }

  /// Jurisdiction scope: ward admins see their ward, local body admins the
  /// whole municipality (the pilot dataset is one municipality).
  ({String where, List<Object?> args}) _citizenScope({String alias = ''}) {
    final prefix = alias.isEmpty ? '' : '$alias.';
    final user = _user;
    if (user.isWardAdmin && user.wardId != null) {
      return (where: '${prefix}ward_id = ?', args: [user.wardId]);
    }
    return (where: '1 = 1', args: const []);
  }

  // ---- Auth -----------------------------------------------------------------

  @override
  Future<AuthResponse> login(String username, String password) async {
    final db = await _ready();
    final rows = await db.query(DbConstants.users,
        where: 'username = ?', whereArgs: [username], limit: 1);
    if (rows.isEmpty) throw const AuthInvalidCredentialsFailure();

    final row = rows.first;
    final attempts = (row['failed_attempts'] as int?) ?? 0;
    if (attempts >= 5) throw const AuthAccountLockedFailure();

    if (row['password'] != password) {
      await db.update(DbConstants.users, {'failed_attempts': attempts + 1},
          where: 'id = ?', whereArgs: [row['id']]);
      if (attempts + 1 >= 5) throw const AuthAccountLockedFailure();
      throw const AuthInvalidCredentialsFailure();
    }

    await db.update(DbConstants.users, {'failed_attempts': 0},
        where: 'id = ?', whereArgs: [row['id']]);
    return AuthResponse(
      accessToken: 'mock-access-${const Uuid().v4()}',
      refreshToken: 'mock-refresh-${const Uuid().v4()}',
      user: UserAccount.fromMap(row.cast<String, dynamic>()),
    );
  }

  @override
  Future<AuthResponse> refresh(String refreshToken) async {
    await _ready();
    return AuthResponse(
      accessToken: 'mock-access-${const Uuid().v4()}',
      refreshToken: refreshToken,
      user: _user,
    );
  }

  @override
  Future<void> logout() async {
    await _latency();
  }

  @override
  Future<UserAccount> me() async {
    await _ready();
    return _user;
  }

  // ---- Citizens ---------------------------------------------------------------

  @override
  Future<CitizenDetail> createCitizen(CitizenCreateRequest req) async {
    final db = await _ready();
    final payload = req.json;

    if (payload['consent_recorded_at'] == null ||
        payload['consent_channel'] == null) {
      throw const MissingConsentFailure();
    }
    await _guardDuplicates(db,
        nid: payload['nid'] as String?,
        citizenshipNoNorm: payload['citizenship_no_norm'] as String?);

    final user = _user;
    final id = await db.transaction((txn) => _writer.insert(txn, payload,
        syncStatus: 'synced',
        versionNumber: 1,
        createdBy: user.id,
        wardId: user.wardId ?? payload['ward_id'] as String?));
    await _eligibility.recomputeFor(db, id);
    return _detail(db, id);
  }

  Future<void> _guardDuplicates(Database db,
      {String? nid, String? citizenshipNoNorm, String? excludeId}) async {
    final exclusion = excludeId == null ? '' : ' AND id != ?';
    if (nid != null && nid.isNotEmpty) {
      final hit = await db.query(DbConstants.citizen,
          columns: ['id'],
          where: 'nid = ? AND is_active = 1$exclusion',
          whereArgs: [nid, if (excludeId != null) excludeId],
          limit: 1);
      if (hit.isNotEmpty) throw const DuplicateNidFailure();
    }
    if (citizenshipNoNorm != null && citizenshipNoNorm.isNotEmpty) {
      final hit = await db.query(DbConstants.citizen,
          columns: ['id'],
          where: 'citizenship_no_norm = ? AND is_active = 1$exclusion',
          whereArgs: [citizenshipNoNorm, if (excludeId != null) excludeId],
          limit: 1);
      if (hit.isNotEmpty) throw const DuplicateCitizenshipFailure();
    }
  }

  @override
  Future<PageResult<CitizenSummary>> listCitizens(CitizenQuery q) async {
    final db = await _ready();
    final scope = _citizenScope();
    final where = StringBuffer('is_active = 1 AND ${scope.where}');
    final args = <Object?>[...scope.args];
    if (q.search.isNotEmpty) {
      where.write(
          ' AND (name_en LIKE ? OR name_np LIKE ? OR citizenship_no LIKE ?)');
      final like = '%${q.search}%';
      args.addAll([like, like, like]);
    }
    if (q.syncStatus != null) {
      where.write(' AND sync_status = ?');
      args.add(q.syncStatus!.value);
    }
    if (q.wardId != null) {
      where.write(' AND ward_id = ?');
      args.add(q.wardId);
    }
    final rows = await db.query(DbConstants.citizen,
        where: where.toString(), whereArgs: args, orderBy: 'name_en ASC');
    return PageResult(
      items: [
        for (final row in rows)
          CitizenSummary.fromMap(row.cast<String, dynamic>()),
      ],
      totalItems: rows.length,
    );
  }

  @override
  Future<CitizenDetail> getCitizen(String id) async {
    final db = await _ready();
    return _detail(db, id);
  }

  Future<CitizenDetail> _detail(Database db, String id) async {
    final rows = await db.query(DbConstants.citizen,
        where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) throw const CitizenNotFoundFailure();
    final citizen = rows.first.cast<String, dynamic>();

    Future<Map<String, dynamic>?> satellite(String table) async {
      final r = await db.query(table,
          where: 'citizen_id = ?', whereArgs: [id], limit: 1);
      return r.isEmpty ? null : r.first.cast<String, dynamic>();
    }

    Map<String, dynamic>? household;
    if (citizen['household_id'] != null) {
      final r = await db.query(DbConstants.household,
          where: 'id = ?', whereArgs: [citizen['household_id']], limit: 1);
      if (r.isNotEmpty) household = r.first.cast<String, dynamic>();
    }
    final links = await db.query(DbConstants.familyLink,
        where: 'citizen_id = ?', whereArgs: [id]);

    return CitizenDetail(
      summary: CitizenSummary.fromMap(citizen),
      citizen: citizen,
      employment: await satellite(DbConstants.employmentProfile),
      disability: await satellite(DbConstants.disabilityProfile),
      education: await satellite(DbConstants.educationRecord),
      household: household,
      gis: await satellite(DbConstants.citizenGis),
      familyLinks: [
        for (final row in links)
          FamilyLinkModel.fromMap(row.cast<String, dynamic>()),
      ],
    );
  }

  @override
  Future<EditApprovalModel> submitEdit(String id, EditRequest req) async {
    final db = await _ready();
    final rows = await db.query(DbConstants.citizen,
        where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) throw const CitizenNotFoundFailure();
    final citizen = rows.first;

    // Snapshot only the fields being changed — the diff the approver reviews.
    final oldValues = {
      for (final key in req.newValues.keys)
        if (citizen.containsKey(key)) key: citizen[key],
    };
    final approval = EditApprovalModel(
      id: const Uuid().v4(),
      citizenId: id,
      submittedBy: _user.id,
      status: EditApprovalStatus.pendingApproval,
      oldValues: oldValues,
      newValues: req.newValues,
      reason: req.reason,
      createdAt: DateTime.now(),
    );
    await db.insert(DbConstants.editApproval, approval.toMap());
    return approval;
  }

  @override
  Future<List<EligibilityResultModel>> getEligibility(String id) async {
    final db = await _ready();
    final rows = await db.query(DbConstants.eligibilityResult,
        where: 'citizen_id = ?', whereArgs: [id], orderBy: 'benefit_type');
    return [
      for (final row in rows)
        EligibilityResultModel.fromMap(row.cast<String, dynamic>()),
    ];
  }

  @override
  Future<List<EligibilityResultModel>> recalculateEligibility(
      String id) async {
    final db = await _ready();
    await _eligibility.recomputeFor(db, id);
    return getEligibility(id);
  }

  @override
  Future<List<FamilyLinkModel>> getFamily(String id) async {
    final db = await _ready();
    final rows = await db.query(DbConstants.familyLink,
        where: 'citizen_id = ?', whereArgs: [id]);
    return [
      for (final row in rows)
        FamilyLinkModel.fromMap(row.cast<String, dynamic>()),
    ];
  }

  @override
  Future<FamilyLinkModel> addFamily(String id, FamilyLinkRequest r) async {
    final db = await _ready();

    String? relatedId = r.relatedCitizenId;
    var status = FamilyLinkStatus.pending;
    if (relatedId != null) {
      status = FamilyLinkStatus.linked;
    } else if ((r.relatedCitizenshipNo ?? '').isNotEmpty) {
      final norm = r.relatedCitizenshipNo!
          .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
          .toUpperCase();
      final match = await db.query(DbConstants.citizen,
          columns: ['id'],
          where: 'citizenship_no_norm = ? AND is_active = 1',
          whereArgs: [norm],
          limit: 1);
      if (match.isNotEmpty) {
        relatedId = match.first['id'] as String;
        status = FamilyLinkStatus.linked;
      }
    }

    final link = FamilyLinkModel(
      id: const Uuid().v4(),
      citizenId: id,
      relationType: r.relationType,
      relatedCitizenId: relatedId,
      relatedNameText: r.relatedNameText,
      relatedCitizenshipNo: r.relatedCitizenshipNo,
      linkStatus: status,
    );
    await db.insert(DbConstants.familyLink, {
      ...link.toMap(),
      'created_at': DateTime.now().toIso8601String(),
    });
    return link;
  }

  // ---- Edit approvals -----------------------------------------------------------

  @override
  Future<List<EditApprovalModel>> listEditApprovals() async {
    final db = await _ready();
    final rows = await db.rawQuery('''
      SELECT ea.*, c.name_en AS citizen_name
      FROM ${DbConstants.editApproval} ea
      LEFT JOIN ${DbConstants.citizen} c ON c.id = ea.citizen_id
      WHERE ea.status IN ('PENDING_APPROVAL', 'CAO_REVIEW')
      ORDER BY ea.created_at DESC
    ''');
    return [
      for (final row in rows)
        EditApprovalModel.fromMap(row.cast<String, dynamic>()),
    ];
  }

  @override
  Future<void> approveEdit(String approvalId) async {
    final db = await _ready();
    final rows = await db.query(DbConstants.editApproval,
        where: 'id = ?', whereArgs: [approvalId], limit: 1);
    if (rows.isEmpty) throw const NotFoundFailure('Edit approval');
    final approval =
        EditApprovalModel.fromMap(rows.first.cast<String, dynamic>());

    if (approval.status != EditApprovalStatus.pendingApproval &&
        approval.status != EditApprovalStatus.caoReview) {
      throw InvalidStateTransitionFailure(
          'Approval is already ${approval.status.label}.');
    }
    if (approval.submittedBy == _user.id) {
      throw const SelfApprovalFailure();
    }

    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      // Only whitelist real citizen columns from the proposal.
      final citizenRows = await txn.query(DbConstants.citizen,
          where: 'id = ?', whereArgs: [approval.citizenId], limit: 1);
      if (citizenRows.isNotEmpty) {
        final row = citizenRows.first;
        final updates = {
          for (final entry in approval.newValues.entries)
            if (row.containsKey(entry.key)) entry.key: entry.value,
        };
        await txn.update(
          DbConstants.citizen,
          {
            ...updates,
            'version_number': (row['version_number'] as int) + 1,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [approval.citizenId],
        );
      }
      await txn.update(
        DbConstants.editApproval,
        {
          'status': EditApprovalStatus.approved.value,
          'reviewed_by': _user.id,
          'reviewed_at': now,
        },
        where: 'id = ?',
        whereArgs: [approvalId],
      );
    });
    await _eligibility.recomputeFor(db, approval.citizenId);
  }

  @override
  Future<void> rejectEdit(String approvalId, String reason) async {
    final db = await _ready();
    final count = await db.update(
      DbConstants.editApproval,
      {
        'status': EditApprovalStatus.rejected.value,
        'reviewed_by': _user.id,
        'review_reason': reason,
        'reviewed_at': DateTime.now().toIso8601String(),
      },
      where: "id = ? AND status IN ('PENDING_APPROVAL', 'CAO_REVIEW')",
      whereArgs: [approvalId],
    );
    if (count == 0) throw const NotFoundFailure('Pending edit approval');
  }

  // ---- ID cards -----------------------------------------------------------------

  static const Map<IdCardType, BenefitType> _cardBenefit = {
    IdCardType.unemployment: BenefitType.unemploymentId,
    IdCardType.disability: BenefitType.disabilityId,
    IdCardType.seniorCitizen: BenefitType.seniorCitizenAllowance,
    IdCardType.singleWoman: BenefitType.singleWomanAllowance,
    IdCardType.poverty: BenefitType.foodSubsidy,
  };

  @override
  Future<IdCardModel> initiateIdCard(IdCardInitiateRequest r) async {
    final db = await _ready();

    // Eligibility gate (§10.5). FARMER has no benefit rule — it keys off the
    // employment category instead.
    if (r.cardType == IdCardType.farmer) {
      final rows = await db.query(DbConstants.employmentProfile,
          where: "citizen_id = ? AND category = 'FARMER'",
          whereArgs: [r.citizenId],
          limit: 1);
      if (rows.isEmpty) throw const IdCardNotEligibleFailure();
    } else {
      final benefit = _cardBenefit[r.cardType]!;
      final rows = await db.query(DbConstants.eligibilityResult,
          where: 'citizen_id = ? AND benefit_type = ? AND eligible = 1',
          whereArgs: [r.citizenId, benefit.value],
          limit: 1);
      if (rows.isEmpty) throw const IdCardNotEligibleFailure();
    }

    final now = DateTime.now();
    final card = IdCardModel(
      id: const Uuid().v4(),
      citizenId: r.citizenId,
      cardType: r.cardType,
      status: IdCardStatus.initiated,
      initiatedBy: _user.id,
      initiatedAt: now,
      updatedAt: now,
    );
    await db.insert(DbConstants.idCard, card.toMap());
    return card;
  }

  @override
  Future<List<IdCardModel>> listIdCards({String? citizenId}) async {
    final db = await _ready();
    final scope = _citizenScope(alias: 'c');
    final rows = await db.rawQuery('''
      SELECT ic.*, c.name_en AS citizen_name
      FROM ${DbConstants.idCard} ic
      LEFT JOIN ${DbConstants.citizen} c ON c.id = ic.citizen_id
      WHERE ${citizenId != null ? 'ic.citizen_id = ?' : scope.where}
      ORDER BY ic.initiated_at DESC
    ''', citizenId != null ? [citizenId] : scope.args);
    return [
      for (final row in rows) IdCardModel.fromMap(row.cast<String, dynamic>()),
    ];
  }

  Future<IdCardModel> _card(Database db, String id) async {
    final rows = await db.query(DbConstants.idCard,
        where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) throw const NotFoundFailure('ID card');
    return IdCardModel.fromMap(rows.first.cast<String, dynamic>());
  }

  @override
  Future<void> approveIdCard(String id) async {
    final db = await _ready();
    final card = await _card(db, id);
    const allowed = [
      IdCardStatus.initiated,
      IdCardStatus.pendingApproval,
      IdCardStatus.caoReview,
    ];
    if (!allowed.contains(card.status)) {
      throw InvalidStateTransitionFailure(
          'Cannot approve a card in state ${card.status.label}.');
    }
    // The real pipeline walks PDF_GENERATION → QR_SIGNED → SMS_PENDING →
    // APPROVED server-side; the mock lands on APPROVED with fake artifacts.
    final now = DateTime.now();
    await db.update(
      DbConstants.idCard,
      {
        'status': IdCardStatus.approved.value,
        'pdf_url': 'https://mock.kathmandu.gov.np/id-cards/$id.pdf',
        'qr_hash': const Uuid().v4().replaceAll('-', '').substring(0, 16),
        'updated_at': now.toIso8601String(),
        'expires_at':
            DateTime(now.year + 5, now.month, now.day).toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> rejectIdCard(String id, String reason) async {
    final db = await _ready();
    final card = await _card(db, id);
    if (card.status.isTerminal) {
      throw InvalidStateTransitionFailure(
          'Cannot reject a card in state ${card.status.label}.');
    }
    await db.update(
      DbConstants.idCard,
      {
        'status': IdCardStatus.rejected.value,
        'reason': reason,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> collectIdCard(String id) async {
    final db = await _ready();
    final card = await _card(db, id);
    if (!card.status.isCollectable) {
      throw InvalidStateTransitionFailure(
          'Only an APPROVED card can be collected (current: ${card.status.label}).');
    }
    await db.update(
      DbConstants.idCard,
      {
        'status': IdCardStatus.collected.value,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> revokeIdCard(String id, String reason) async {
    final db = await _ready();
    final card = await _card(db, id);
    const allowed = [IdCardStatus.approved, IdCardStatus.collected];
    if (!allowed.contains(card.status)) {
      throw InvalidStateTransitionFailure(
          'Cannot revoke a card in state ${card.status.label}.');
    }
    await db.update(
      DbConstants.idCard,
      {
        'status': IdCardStatus.revoked.value,
        'reason': reason,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---- Grievances ---------------------------------------------------------------

  @override
  Future<GrievanceModel> fileGrievance(GrievanceRequest r) async {
    final db = await _ready();
    final count = Sqflite.firstIntValue(await db
            .rawQuery('SELECT COUNT(*) FROM ${DbConstants.grievance}')) ??
        0;
    final now = DateTime.now();
    final grievance = GrievanceModel(
      id: const Uuid().v4(),
      category: r.category,
      status: GrievanceStatus.received,
      citizenId: r.citizenId,
      trackingCode:
          'GRV-${now.year}-${(count + 101).toString().padLeft(6, '0')}',
      description: r.description,
      attachmentUrls: r.attachmentUrls,
      filedBy: _user.id,
      filedAt: now,
      updatedAt: now,
    );
    await db.insert(DbConstants.grievance, grievance.toMap());
    return grievance;
  }

  @override
  Future<PageResult<GrievanceModel>> listGrievances(GrievanceQuery q) async {
    final db = await _ready();
    final scope = _citizenScope(alias: 'c');
    final args = <Object?>[...scope.args];
    var statusFilter = '';
    if (q.status != null) {
      statusFilter = ' AND g.status = ?';
      args.add(q.status!.value);
    }
    final rows = await db.rawQuery('''
      SELECT g.*, c.name_en AS citizen_name
      FROM ${DbConstants.grievance} g
      LEFT JOIN ${DbConstants.citizen} c ON c.id = g.citizen_id
      WHERE (g.citizen_id IS NULL OR ${scope.where})$statusFilter
      ORDER BY g.filed_at DESC
    ''', args);
    return PageResult(
      items: [
        for (final row in rows)
          GrievanceModel.fromMap(row.cast<String, dynamic>()),
      ],
      totalItems: rows.length,
    );
  }

  @override
  Future<GrievanceModel> trackGrievance(String trackingCode) async {
    final db = await _ready();
    final rows = await db.query(DbConstants.grievance,
        where: 'tracking_code = ?', whereArgs: [trackingCode.trim()], limit: 1);
    if (rows.isEmpty) throw const NotFoundFailure('Grievance');
    return GrievanceModel.fromMap(rows.first.cast<String, dynamic>());
  }

  @override
  Future<void> reopenGrievance(String id) async {
    final db = await _ready();
    final rows = await db.query(DbConstants.grievance,
        where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) throw const NotFoundFailure('Grievance');
    final grievance = GrievanceModel.fromMap(rows.first.cast<String, dynamic>());
    if (!grievance.canReopen) throw const GrievanceReopenWindowFailure();
    await db.update(
      DbConstants.grievance,
      {
        'status': GrievanceStatus.reopened.value,
        'closed_at': null,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---- Offline sync ---------------------------------------------------------------

  @override
  Future<SyncSubmitResponse> submitBatch(SyncBatchRequest r) async {
    final db = await _ready();

    // Idempotency: a batch UUID that was already processed is acknowledged
    // without re-processing — the retry-after-timeout case (§9 hard rule).
    final existing = await db.query(DbConstants.syncBatch,
        where: 'id = ?', whereArgs: [r.batchId], limit: 1);
    if (existing.isNotEmpty) {
      return SyncSubmitResponse(batchId: r.batchId, alreadyProcessed: true);
    }

    final now = DateTime.now().toIso8601String();
    await db.insert(DbConstants.syncBatch, {
      'id': r.batchId,
      'ward_id': _session.currentUser?.wardId,
      'submitted_by': r.submittedBy,
      'device_id': r.deviceId,
      'record_count': r.records.length,
      'status': SyncBatchStatus.processing.value,
      'submitted_at': now,
    });

    // Process synchronously (the real server is async — the app polls).
    final results = <Map<String, dynamic>>[];
    var conflicts = 0;
    for (final record in r.records) {
      final injectConflict = await _shouldInjectConflict(db);
      if (injectConflict) {
        conflicts++;
        final conflictId = await _registerConflict(db, record);
        results.add({
          'local_record_id': record.localRecordId,
          'accepted': false,
          'conflict_id': conflictId,
        });
      } else {
        results.add({
          'local_record_id': record.localRecordId,
          'accepted': true,
          'server_id': record.data['id'],
          'new_version_number': record.versionNumber + 1,
        });
      }
    }

    await db.update(
      DbConstants.syncBatch,
      {
        'status': SyncBatchStatus.completed.value,
        'conflict_count': conflicts,
        'completed_at': DateTime.now().toIso8601String(),
        'results': jsonEncode(results),
      },
      where: 'id = ?',
      whereArgs: [r.batchId],
    );
    return SyncSubmitResponse(batchId: r.batchId, alreadyProcessed: false);
  }

  /// Every [AppConstants.mockConflictEvery]-th record ever synced raises a
  /// synthetic version conflict (meta-persisted counter).
  Future<bool> _shouldInjectConflict(Database db) async {
    if (AppConstants.mockConflictEvery <= 0) return false;
    final raw = await _database.readMeta('mock_sync_counter');
    final counter = (int.tryParse(raw ?? '') ?? 0) + 1;
    await _database.writeMeta('mock_sync_counter', '$counter');
    return counter % AppConstants.mockConflictEvery == 0;
  }

  Future<String> _registerConflict(Database db, SyncRecord record) async {
    final device = record.data;
    final server = Map<String, dynamic>.from(device)
      ..['phone'] = '9800000000'
      ..['tole'] = '${device['tole'] ?? ''} (updated at ward office)'
      ..['version_number'] = record.versionNumber + 1;
    final conflictId = const Uuid().v4();
    await db.insert(DbConstants.syncConflictRegistry, {
      'id': conflictId,
      'citizen_id': device['id'],
      'local_record_id': record.localRecordId,
      'server_version': jsonEncode(server),
      'device_version': jsonEncode(device),
      'conflicting_fields': jsonEncode(['phone', 'tole']),
      'resolution': ConflictResolution.pendingReview.value,
      'created_at': DateTime.now().toIso8601String(),
    });
    return conflictId;
  }

  @override
  Future<SyncBatchStatusDto> getBatchStatus(String batchId) async {
    final db = await _ready();
    final rows = await db.query(DbConstants.syncBatch,
        where: 'id = ?', whereArgs: [batchId], limit: 1);
    if (rows.isEmpty) throw const NotFoundFailure('Sync batch');
    final row = rows.first;
    final rawResults = row['results'] as String?;
    return SyncBatchStatusDto(
      batchId: batchId,
      status: SyncBatchStatus.fromValue(row['status'] as String),
      errorMessage: row['error_message'] as String?,
      results: [
        if (rawResults != null && rawResults.isNotEmpty)
          for (final raw in jsonDecode(rawResults) as List)
            SyncRecordResult(
              localRecordId: (raw as Map)['local_record_id'] as String,
              accepted: raw['accepted'] as bool,
              serverId: raw['server_id'] as String?,
              newVersionNumber: raw['new_version_number'] as int?,
              conflictId: raw['conflict_id'] as String?,
            ),
      ],
    );
  }

  @override
  Future<List<SyncConflictModel>> listConflicts() async {
    final db = await _ready();
    final rows = await db.rawQuery('''
      SELECT sc.*, c.name_en AS citizen_name
      FROM ${DbConstants.syncConflictRegistry} sc
      LEFT JOIN ${DbConstants.citizen} c
        ON c.id = sc.citizen_id OR c.local_record_id = sc.local_record_id
      WHERE sc.resolution = 'PENDING_REVIEW'
      ORDER BY sc.created_at DESC
    ''');
    return [
      for (final row in rows)
        SyncConflictModel.fromMap(row.cast<String, dynamic>()),
    ];
  }

  @override
  Future<void> resolveConflict(String id, ConflictResolutionRequest res) async {
    final db = await _ready();
    final rows = await db.query(DbConstants.syncConflictRegistry,
        where: "id = ? AND resolution = 'PENDING_REVIEW'",
        whereArgs: [id],
        limit: 1);
    if (rows.isEmpty) throw const NotFoundFailure('Pending conflict');
    final conflict =
        SyncConflictModel.fromMap(rows.first.cast<String, dynamic>());

    final citizenId =
        conflict.citizenId ?? conflict.deviceVersion['id'] as String?;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      if (citizenId != null) {
        final citizenRows = await txn.query(DbConstants.citizen,
            where: 'id = ? OR local_record_id = ?',
            whereArgs: [citizenId, conflict.localRecordId],
            limit: 1);
        if (citizenRows.isNotEmpty) {
          final row = citizenRows.first;
          final serverVersion =
              (conflict.serverVersion['version_number'] as int?) ??
                  (row['version_number'] as int) + 1;

          // Never copy device/sync bookkeeping out of a version snapshot —
          // resolution decides the DATA; the record always ends up synced.
          const bookkeeping = {
            'id', 'local_record_id', 'device_id', 'sync_status',
            'last_synced_at', 'pending_batch_id', 'version_number',
            'retry_count', 'last_error', 'created_at', 'updated_at',
          };
          final updates = <String, Object?>{};
          switch (res.resolution) {
            case ConflictResolution.resolvedServer:
              for (final entry in conflict.serverVersion.entries) {
                if (row.containsKey(entry.key) &&
                    !bookkeeping.contains(entry.key)) {
                  updates[entry.key] = entry.value;
                }
              }
              updates['version_number'] = serverVersion;
            case ConflictResolution.resolvedDevice:
              // Device copy wins — server would accept it as a new version.
              updates['version_number'] = serverVersion + 1;
            case ConflictResolution.resolvedMerge:
              for (final entry in (res.mergedValues ?? const {}).entries) {
                if (row.containsKey(entry.key) &&
                    !bookkeeping.contains(entry.key)) {
                  updates[entry.key] = entry.value;
                }
              }
              updates['version_number'] = serverVersion + 1;
            case ConflictResolution.pendingReview:
              throw const InvalidStateTransitionFailure(
                  'PENDING_REVIEW is not a resolution.');
          }
          updates.addAll({
            'sync_status': 'synced',
            'last_synced_at': now,
            'updated_at': now,
            'pending_batch_id': null,
          });
          await txn.update(DbConstants.citizen, updates,
              where: 'id = ?', whereArgs: [row['id']]);
        }
      }
      await txn.update(
        DbConstants.syncConflictRegistry,
        {
          'resolution': res.resolution.value,
          'resolved_by': _user.id,
          'resolved_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  // ---- Benefits ---------------------------------------------------------------

  @override
  Future<void> disburse(DisbursementRequest r) async {
    final db = await _ready();
    await db.insert(DbConstants.benefitDisbursement, {
      'id': const Uuid().v4(),
      'citizen_id': r.citizenId,
      'benefit_type': r.benefitType.value,
      'amount_npr': r.amountNpr,
      'method': r.method.value,
      'period': r.period,
      'proof_photo_url': r.proofPhotoUrl,
      'disbursed_by': _user.id,
      'disbursed_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<List<BenefitDisbursementModel>> listDisbursements(
      {String? citizenId}) async {
    final db = await _ready();
    final rows = await db.query(
      DbConstants.benefitDisbursement,
      where: citizenId != null ? 'citizen_id = ?' : null,
      whereArgs: citizenId != null ? [citizenId] : null,
      orderBy: 'disbursed_at DESC',
    );
    return [
      for (final row in rows)
        BenefitDisbursementModel.fromMap(row.cast<String, dynamic>()),
    ];
  }

  // ---- Analytics ---------------------------------------------------------------

  @override
  Future<WardAnalyticsModel> getWardAnalytics(String wardId) async {
    final db = await _ready();
    final user = _user;
    if (user.isWardAdmin && user.wardId != wardId) {
      throw const WardOutOfJurisdictionFailure();
    }

    /// Runs a `GROUP BY` query aliased as `k`/`n` and returns it as a map,
    /// dropping any null-key group (e.g. a citizen with no employment row).
    Future<Map<String, int>> countBy(String sql, List<Object?> args) async {
      final rows = await db.rawQuery(sql, args);
      return {
        for (final row in rows)
          if (row['k'] != null) row['k'] as String: row['n'] as int,
      };
    }

    final wardRows = await db.query(DbConstants.ward,
        columns: ['ward_no'], where: 'id = ?', whereArgs: [wardId], limit: 1);
    final wardNo = wardRows.isEmpty ? 0 : wardRows.first['ward_no'] as int;

    final totalCitizens = Sqflite.firstIntValue(await db.rawQuery(
          'SELECT COUNT(*) FROM ${DbConstants.citizen} '
          'WHERE ward_id = ? AND is_active = 1',
          [wardId],
        )) ??
        0;

    final sexBreakdown = await countBy(
      'SELECT sex AS k, COUNT(*) AS n FROM ${DbConstants.citizen} '
      'WHERE ward_id = ? AND is_active = 1 GROUP BY sex',
      [wardId],
    );

    final syncStatusBreakdown = await countBy(
      'SELECT sync_status AS k, COUNT(*) AS n FROM ${DbConstants.citizen} '
      'WHERE ward_id = ? AND is_active = 1 GROUP BY sync_status',
      [wardId],
    );

    final employmentBreakdown = await countBy(
      'SELECT e.category AS k, COUNT(*) AS n '
      'FROM ${DbConstants.employmentProfile} e '
      'JOIN ${DbConstants.citizen} c ON c.id = e.citizen_id '
      'WHERE c.ward_id = ? AND c.is_active = 1 GROUP BY e.category',
      [wardId],
    );

    final educationBreakdown = await countBy(
      'SELECT ed.level AS k, COUNT(*) AS n '
      'FROM ${DbConstants.educationRecord} ed '
      'JOIN ${DbConstants.citizen} c ON c.id = ed.citizen_id '
      'WHERE c.ward_id = ? AND c.is_active = 1 GROUP BY ed.level',
      [wardId],
    );

    final disabilityTypeBreakdown = await countBy(
      'SELECT d.disability_type AS k, COUNT(*) AS n '
      'FROM ${DbConstants.disabilityProfile} d '
      'JOIN ${DbConstants.citizen} c ON c.id = d.citizen_id '
      'WHERE c.ward_id = ? AND c.is_active = 1 GROUP BY d.disability_type',
      [wardId],
    );
    final disabilityCount =
        disabilityTypeBreakdown.values.fold(0, (a, b) => a + b);

    final houseTypeBreakdown = await countBy(
      'SELECT house_type AS k, COUNT(*) AS n FROM ${DbConstants.household} '
      'WHERE ward_id = ? GROUP BY house_type',
      [wardId],
    );
    final electricityBreakdown = await countBy(
      'SELECT electricity AS k, COUNT(*) AS n FROM ${DbConstants.household} '
      'WHERE ward_id = ? GROUP BY electricity',
      [wardId],
    );
    final waterSourceBreakdown = await countBy(
      'SELECT water_source AS k, COUNT(*) AS n FROM ${DbConstants.household} '
      'WHERE ward_id = ? GROUP BY water_source',
      [wardId],
    );
    final sanitationBreakdown = await countBy(
      'SELECT sanitation AS k, COUNT(*) AS n FROM ${DbConstants.household} '
      'WHERE ward_id = ? GROUP BY sanitation',
      [wardId],
    );
    final internetAccessBreakdown = await countBy(
      'SELECT internet_access AS k, COUNT(*) AS n '
      'FROM ${DbConstants.household} WHERE ward_id = ? '
      'GROUP BY internet_access',
      [wardId],
    );

    final eligibleBenefitCounts = await countBy(
      'SELECT er.benefit_type AS k, COUNT(DISTINCT er.citizen_id) AS n '
      'FROM ${DbConstants.eligibilityResult} er '
      'JOIN ${DbConstants.citizen} c ON c.id = er.citizen_id '
      'WHERE c.ward_id = ? AND c.is_active = 1 AND er.eligible = 1 '
      'GROUP BY er.benefit_type',
      [wardId],
    );

    final disbursedRows = await db.rawQuery(
      'SELECT SUM(bd.amount_npr) AS total '
      'FROM ${DbConstants.benefitDisbursement} bd '
      'JOIN ${DbConstants.citizen} c ON c.id = bd.citizen_id '
      'WHERE c.ward_id = ?',
      [wardId],
    );
    final totalDisbursedNpr =
        (disbursedRows.first['total'] as num?)?.toDouble() ?? 0;

    final idCardStatusBreakdown = await countBy(
      'SELECT ic.status AS k, COUNT(*) AS n FROM ${DbConstants.idCard} ic '
      'JOIN ${DbConstants.citizen} c ON c.id = ic.citizen_id '
      'WHERE c.ward_id = ? GROUP BY ic.status',
      [wardId],
    );

    final grievanceStatusBreakdown = await countBy(
      'SELECT g.status AS k, COUNT(*) AS n FROM ${DbConstants.grievance} g '
      'JOIN ${DbConstants.citizen} c ON c.id = g.citizen_id '
      'WHERE c.ward_id = ? GROUP BY g.status',
      [wardId],
    );

    // Age bands: SQLite date math is fiddly, so bucket in Dart using the
    // same helper the eligibility engine uses for "age >= N" rules.
    final dobRows = await db.query(
      DbConstants.citizen,
      columns: ['dob'],
      where: 'ward_id = ? AND is_active = 1',
      whereArgs: [wardId],
    );
    final ageBandBreakdown = <String, int>{};
    for (final row in dobRows) {
      final age = RuleEngine.ageFromDob(row['dob'] as String?);
      if (age == null) continue;
      final band = age < 18 ? '0-17' : (age < 60 ? '18-59' : '60+');
      ageBandBreakdown[band] = (ageBandBreakdown[band] ?? 0) + 1;
    }

    final poiRows = await db.query(DbConstants.poi,
        where: 'ward_id = ?', whereArgs: [wardId], orderBy: 'category, name');
    final facilities = [
      for (final row in poiRows)
        WardFacility(
          name: row['name'] as String,
          nameNp: row['name_np'] as String?,
          category: row['category'] as String,
        ),
    ];

    return WardAnalyticsModel(
      wardId: wardId,
      wardNo: wardNo,
      totalCitizens: totalCitizens,
      sexBreakdown: sexBreakdown,
      ageBandBreakdown: ageBandBreakdown,
      syncStatusBreakdown: syncStatusBreakdown,
      employmentBreakdown: employmentBreakdown,
      educationBreakdown: educationBreakdown,
      disabilityCount: disabilityCount,
      disabilityTypeBreakdown: disabilityTypeBreakdown,
      houseTypeBreakdown: houseTypeBreakdown,
      electricityBreakdown: electricityBreakdown,
      waterSourceBreakdown: waterSourceBreakdown,
      sanitationBreakdown: sanitationBreakdown,
      internetAccessBreakdown: internetAccessBreakdown,
      eligibleBenefitCounts: eligibleBenefitCounts,
      totalDisbursedNpr: totalDisbursedNpr,
      idCardStatusBreakdown: idCardStatusBreakdown,
      grievanceStatusBreakdown: grievanceStatusBreakdown,
      facilities: facilities,
    );
  }
}
