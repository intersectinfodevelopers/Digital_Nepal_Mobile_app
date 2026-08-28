import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/session/session_manager.dart';
import '../../../../core/utils/masking.dart';
import '../../../../data/datasources/remote/remote_api.dart';
import '../../../../data/dto/api_dtos.dart';
import '../../../../data/models/workflow_models.dart';
import '../../../../shared/widgets/app_snack_bar.dart';
import '../../../../shared/widgets/connectivity_banner.dart';
import '../../../../shared/widgets/form_section_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../data/datasources/citizen_local_datasource.dart';
import 'edit_citizen_screen.dart';

/// Full view of one registered citizen — every module captured during
/// registration (straight from the on-device record, identical online and
/// offline), plus eligibility and ID-card workflows served by the RemoteApi.
///
/// Role gating (§13 / §10): Ward Admins see a masked NID and can initiate /
/// collect ID cards; Local Body Admins see full PII and can approve / reject /
/// revoke cards, recalculate eligibility, and record disbursements. Edits are
/// proposals — the Edit action opens [EditCitizenScreen].
class CitizenDetailScreen extends StatefulWidget {
  const CitizenDetailScreen({super.key, required this.record});

  final LocalCitizenRecord record;

  @override
  State<CitizenDetailScreen> createState() => _CitizenDetailScreenState();
}

class _CitizenDetailScreenState extends State<CitizenDetailScreen> {
  final CitizenLocalDatasource _local = CitizenLocalDatasource();

  Map<String, dynamic>? _payload;
  List<EligibilityResultModel> _eligibility = const [];
  List<IdCardModel> _idCards = const [];
  bool _loading = true;

  RemoteApi get _api => getIt<RemoteApi>();
  UserRole? get _role => getIt<SessionManager>().currentUser?.role;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final payload = await _local.payloadFor(widget.record.localRecordId);
    var eligibility = const <EligibilityResultModel>[];
    var idCards = const <IdCardModel>[];
    final citizenId = payload?['id'] as String?;
    if (citizenId != null) {
      try {
        eligibility = await _api.getEligibility(citizenId);
        idCards = await _api.listIdCards(citizenId: citizenId);
      } on AppFailure {
        // Workflow data is server-backed; the census record still renders.
      }
    }
    if (!mounted) return;
    setState(() {
      _payload = payload;
      _eligibility = eligibility;
      _idCards = idCards;
      _loading = false;
    });
  }

  Future<void> _openEdit() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditCitizenScreen(citizen: _payload!),
      ),
    );
    if (changed == true) _load();
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      if (mounted) showAppSnackBar(context, success, color: AppColors.success);
      await _load();
    } on AppFailure catch (f) {
      if (mounted) showAppSnackBar(context, f.message, color: AppColors.danger);
    }
  }

  Future<void> _initiateCard() async {
    final cardType = await showDialog<IdCardType>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Initiate ID Card'),
        children: [
          for (final type in IdCardType.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(type),
              child: Text('${type.label}  ·  ${type.labelNp}'),
            ),
        ],
      ),
    );
    if (cardType == null) return;
    await _run(
      () => _api.initiateIdCard(IdCardInitiateRequest(
        citizenId: _payload!['id'] as String,
        cardType: cardType,
      )),
      '${cardType.label} initiated.',
    );
  }

  Future<void> _reasonAction(
      String title, Future<void> Function(String reason) action) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Reason (required)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (reason == null || reason.isEmpty) return;
    await _run(() => action(reason), '$title — done.');
  }

  Future<void> _disburse(BenefitType benefit) async {
    final result = await showModalBottomSheet<DisbursementRequest>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DisburseSheet(
        citizenId: _payload!['id'] as String,
        benefitType: benefit,
      ),
    );
    if (result == null) return;
    await _run(() => _api.disburse(result), 'Disbursement recorded.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.record.nameEn),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
        actions: [
          if (_payload != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Propose edit',
              onPressed: _openEdit,
            ),
        ],
      ),
      body: Column(
        children: [
          const LiveConnectivityBanner(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _payload == null
                    ? const Center(
                        child: Text(
                          'Record data could not be loaded.',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 14),
                        ),
                      )
                    : _DetailBody(
                        record: widget.record,
                        payload: _payload!,
                        role: _role,
                        eligibility: _eligibility,
                        idCards: _idCards,
                        onRecalculate: () => _run(
                          () => _api
                              .recalculateEligibility(_payload!['id'] as String),
                          'Eligibility recalculated.',
                        ),
                        onDisburse: _disburse,
                        onInitiateCard: _initiateCard,
                        onApproveCard: (card) => _run(
                            () => _api.approveIdCard(card.id), 'Card approved.'),
                        onCollectCard: (card) => _run(
                            () => _api.collectIdCard(card.id),
                            'Card marked collected.'),
                        onRejectCard: (card) => _reasonAction(
                            'Reject card', (r) => _api.rejectIdCard(card.id, r)),
                        onRevokeCard: (card) => _reasonAction(
                            'Revoke card', (r) => _api.revokeIdCard(card.id, r)),
                      ),
          ),
        ],
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.record,
    required this.payload,
    required this.role,
    required this.eligibility,
    required this.idCards,
    required this.onRecalculate,
    required this.onDisburse,
    required this.onInitiateCard,
    required this.onApproveCard,
    required this.onCollectCard,
    required this.onRejectCard,
    required this.onRevokeCard,
  });

  final LocalCitizenRecord record;
  final Map<String, dynamic> payload;
  final UserRole? role;
  final List<EligibilityResultModel> eligibility;
  final List<IdCardModel> idCards;
  final VoidCallback onRecalculate;
  final ValueChanged<BenefitType> onDisburse;
  final VoidCallback onInitiateCard;
  final ValueChanged<IdCardModel> onApproveCard;
  final ValueChanged<IdCardModel> onCollectCard;
  final ValueChanged<IdCardModel> onRejectCard;
  final ValueChanged<IdCardModel> onRevokeCard;

  bool get _isLocalBody => role == UserRole.localBodyAdmin;
  bool get _isWardAdmin => role == UserRole.wardAdmin;

  @override
  Widget build(BuildContext context) {
    final String? photoPath = payload['photo_path'] as String?;
    final familyLinks = (payload['family_links'] as List?) ?? const [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        // Header card: photo, name, status.
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderDark, width: 1),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: photoPath != null && File(photoPath).existsSync()
                    ? Image.file(
                        File(photoPath),
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: 64,
                        height: 64,
                        color: AppColors.surface,
                        child: const Icon(Icons.person,
                            size: 36, color: AppColors.textMuted),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _str(payload['name_en']),
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (_str(payload['name_np']).isNotEmpty)
                      Text(
                        _str(payload['name_np']),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 14,
                        ),
                      ),
                    const SizedBox(height: 6),
                    StatusChip(
                      status: switch (record.syncStatus) {
                        'synced' => WorkStatus.approved,
                        'failed' || 'conflict' => WorkStatus.rejected,
                        _ => WorkStatus.pending,
                      },
                      showDot: true,
                      labelOverride: switch (record.syncStatus) {
                        'synced' => 'Synced',
                        'failed' => 'Sync failed',
                        'conflict' => 'Conflict',
                        _ => 'Pending sync',
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        FormSectionCard(
          title: 'Core Identity',
          children: [
            _row('Citizenship No.', _str(payload['citizenship_no'])),
            // §13: ward staff see the last 4 digits only.
            _row('NID', maskNid(payload['nid'] as String?, role)),
            _row(
              'Date of Birth',
              '${_date(payload['dob'])}'
              '${ageFromDob(payload['dob'] as String?) != null ? '  (age ${ageFromDob(payload['dob'] as String?)})' : ''}',
            ),
            _row('Sex', _pretty(payload['sex'])),
            _row('Phone', _str(payload['phone'])),
            _row('Tole', _str(payload['tole'])),
            _row('Digital Literacy', _pretty(payload['digital_literacy'])),
            _row('Smartphone', _bool(payload['has_smartphone'])),
            _row('Consent Channel', _pretty(payload['consent_channel'])),
            _row('Consent Recorded', _date(payload['consent_recorded_at'])),
          ],
        ),
        const SizedBox(height: 16),

        if (familyLinks.isNotEmpty) ...[
          FormSectionCard(
            title: 'Family',
            children: [
              for (final link in familyLinks.cast<Map<String, dynamic>>())
                _row(
                  _pretty(link['relation_type']),
                  [
                    _str(link['related_name_text']),
                    if (_str(link['related_citizenship_no']).isNotEmpty)
                      '(${_str(link['related_citizenship_no'])})',
                  ].where((s) => s.isNotEmpty).join(' '),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],

        FormSectionCard(
          title: 'Employment',
          children: [
            _row('Category',
                _pretty(_map(payload['employment_profile'])['category'])),
            _row('Income Band',
                _pretty(_map(payload['employment_profile'])['income_band'])),
            for (final entry
                in _map(_map(payload['employment_profile'])['sub_fields'])
                    .entries)
              _row(_pretty(entry.key), _str(entry.value)),
          ],
        ),
        const SizedBox(height: 16),

        FormSectionCard(
          title: 'Education',
          children: [
            _row('Level', _pretty(_map(payload['education_record'])['level'])),
            _row('Status',
                _pretty(_map(payload['education_record'])['status'])),
            _row('Institution',
                _str(_map(payload['education_record'])['institution'])),
            _row('Study Location',
                _str(_map(payload['education_record'])['study_location'])),
          ],
        ),
        const SizedBox(height: 16),

        FormSectionCard(
          title: 'Disability',
          children: payload['disability_profile'] == null
              ? [_row('Status', 'None reported')]
              : [
                  _row(
                      'Type',
                      _pretty(_map(payload['disability_profile'])
                          ['disability_type'])),
                  _row(
                      'Severity — Body',
                      _str(_map(payload['disability_profile'])
                          ['severity_body'])),
                  _row(
                      'Severity — Activity',
                      _str(_map(payload['disability_profile'])
                          ['severity_activity'])),
                  _row(
                      'Severity — Participation',
                      _str(_map(payload['disability_profile'])
                          ['severity_participation'])),
                  _row(
                      'Other Affected Area',
                      _str(_map(payload['disability_profile'])
                          ['affected_area_other'])),
                  _row(
                      'Certificate',
                      _bool(_map(payload['disability_profile'])
                          ['certificate_issued'])),
                ],
        ),
        const SizedBox(height: 16),

        FormSectionCard(
          title: 'Household',
          children: [
            for (final entry in _map(payload['household']).entries)
              _row(_pretty(entry.key), _format(entry.value)),
          ],
        ),
        const SizedBox(height: 16),

        FormSectionCard(
          title: 'Eligibility',
          children: [
            if (eligibility.isEmpty)
              _row('Status', 'No cached results')
            else
              for (final result in eligibility)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          result.benefitType.label,
                          style: const TextStyle(
                            color: AppColors.textDark,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      StatusChip(
                        status: result.eligible
                            ? WorkStatus.approved
                            : WorkStatus.rejected,
                        labelOverride:
                            result.eligible ? 'Eligible' : 'Not eligible',
                      ),
                      if (_isLocalBody && result.eligible)
                        IconButton(
                          icon: const Icon(Icons.payments_outlined,
                              size: 20, color: AppColors.navy),
                          tooltip: 'Record disbursement',
                          onPressed: () => onDisburse(result.benefitType),
                        ),
                    ],
                  ),
                ),
            for (final result in eligibility)
              if (result.eligible &&
                  (result.evidence['passed_rules'] as List?)?.isNotEmpty ==
                      true)
                _row(result.benefitType.label,
                    (result.evidence['passed_rules'] as List).join('; ')),
            if (_isLocalBody) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onRecalculate,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Recalculate eligibility'),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),

        FormSectionCard(
          title: 'ID Cards',
          children: [
            if (idCards.isEmpty) _row('Status', 'No cards initiated'),
            for (final card in idCards) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            card.cardType.label,
                            style: const TextStyle(
                              color: AppColors.textDark,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (card.pdfUrl != null)
                            Text(
                              card.pdfUrl!,
                              style: const TextStyle(
                                  color: AppColors.textMuted, fontSize: 11.5),
                            ),
                          if (card.reason != null)
                            Text(
                              card.reason!,
                              style: const TextStyle(
                                  color: AppColors.danger, fontSize: 11.5),
                            ),
                        ],
                      ),
                    ),
                    StatusChip(
                      status: switch (card.status) {
                        IdCardStatus.approved ||
                        IdCardStatus.collected =>
                          WorkStatus.approved,
                        IdCardStatus.rejected ||
                        IdCardStatus.revoked ||
                        IdCardStatus.expired ||
                        IdCardStatus.pdfError =>
                          WorkStatus.rejected,
                        _ => WorkStatus.pending,
                      },
                      labelOverride: card.status.label,
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 4,
                children: [
                  if (_isLocalBody &&
                      const [
                        IdCardStatus.initiated,
                        IdCardStatus.pendingApproval,
                        IdCardStatus.caoReview,
                      ].contains(card.status)) ...[
                    TextButton(
                        onPressed: () => onApproveCard(card),
                        child: const Text('Approve')),
                    TextButton(
                        onPressed: () => onRejectCard(card),
                        child: const Text('Reject')),
                  ],
                  if (_isWardAdmin && card.status.isCollectable)
                    TextButton(
                        onPressed: () => onCollectCard(card),
                        child: const Text('Mark collected')),
                  if (_isLocalBody &&
                      const [IdCardStatus.approved, IdCardStatus.collected]
                          .contains(card.status))
                    TextButton(
                        onPressed: () => onRevokeCard(card),
                        child: const Text('Revoke')),
                ],
              ),
            ],
            if (_isWardAdmin) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onInitiateCard,
                  icon: const Icon(Icons.badge_outlined, size: 18),
                  label: const Text('Initiate ID card'),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),

        FormSectionCard(
          title: 'Location & Sync',
          children: [
            if (payload['gis'] != null) ...[
              _row('Latitude', _str(_map(payload['gis'])['latitude'])),
              _row('Longitude', _str(_map(payload['gis'])['longitude'])),
              _row('Accuracy (m)',
                  _str(_map(payload['gis'])['location_accuracy_m'])),
            ] else
              _row('GPS', 'Not captured (optional)'),
            _row('Local Record ID', record.localRecordId),
            _row('Registered', _date(record.createdAt.toIso8601String())),
            _row('Sync Status', _pretty(record.syncStatus)),
            if (record.lastError != null)
              _row('Last Error', record.lastError!),
          ],
        ),
      ],
    );
  }

  // --- formatting helpers ---------------------------------------------------

  static Map<String, dynamic> _map(Object? value) =>
      value is Map<String, dynamic> ? value : const {};

  static String _str(Object? value) => value?.toString() ?? '';

  static String _bool(Object? value) =>
      value == true ? 'Yes' : (value == false ? 'No' : '—');

  static String _date(Object? iso) {
    final parsed = iso == null ? null : DateTime.tryParse(iso.toString());
    if (parsed == null) return '—';
    return '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-'
        '${parsed.day.toString().padLeft(2, '0')}';
  }

  /// SNAKE_CASE / snake_case wire names → "Title Case" for display.
  static String _pretty(Object? value) {
    final raw = _str(value);
    if (raw.isEmpty) return '—';
    return raw
        .toLowerCase()
        .split(RegExp(r'[_\s]+'))
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static String _format(Object? value) {
    if (value is bool) return _bool(value);
    final raw = _str(value);
    if (raw.isEmpty) return '—';
    // Uppercase-with-underscore values are wire enums — prettify them.
    return RegExp(r'^[A-Z0-9_]+$').hasMatch(raw) ? _pretty(raw) : raw;
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet for recording a benefit disbursement (Local Body, §10.8).
class _DisburseSheet extends StatefulWidget {
  const _DisburseSheet({required this.citizenId, required this.benefitType});

  final String citizenId;
  final BenefitType benefitType;

  @override
  State<_DisburseSheet> createState() => _DisburseSheetState();
}

class _DisburseSheetState extends State<_DisburseSheet> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _period = TextEditingController();
  DisbursementMethod _method = DisbursementMethod.cash;

  @override
  void dispose() {
    _amount.dispose();
    _period.dispose();
    super.dispose();
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) {
      showAppSnackBar(context, 'Enter a valid amount in NPR.',
          color: AppColors.danger);
      return;
    }
    Navigator.of(context).pop(DisbursementRequest(
      citizenId: widget.citizenId,
      benefitType: widget.benefitType,
      amountNpr: amount,
      method: _method,
      period: _period.text.trim().isEmpty ? null : _period.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Disburse — ${widget.benefitType.label}',
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount (NPR)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<DisbursementMethod>(
            initialValue: _method,
            decoration: const InputDecoration(labelText: 'Method'),
            items: [
              for (final method in DisbursementMethod.values)
                DropdownMenuItem(value: method, child: Text(method.label)),
            ],
            onChanged: (v) =>
                setState(() => _method = v ?? DisbursementMethod.cash),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _period,
            decoration: const InputDecoration(
                labelText: 'Period (optional)', hintText: 'e.g. 2083 Q1'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: _save,
              child: const Text('Record Disbursement'),
            ),
          ),
        ],
      ),
    );
  }
}
