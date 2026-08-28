import '../../../core/network/dio_client.dart';
import '../../dto/api_dtos.dart';
import '../../models/citizen_models.dart';
import '../../models/user_account.dart';
import '../../models/ward_analytics.dart';
import '../../models/workflow_models.dart';
import 'remote_api.dart';

/// SKELETON — the real Java/Spring transport. NOT wired into DI yet.
///
/// Every method documents its exact endpoint, request body, and the success /
/// error responses from the architecture context (§8 + ERR_* catalog). When
/// the backend is provisioned: set `ApiEndpoints.baseUrl`, implement each
/// method with [_client], map ERR_* codes to the failures in
/// `core/error/failures.dart`, and flip `kUseMockApi = false` in
/// `core/di/injection.dart`. Nothing else in the app changes.
///
/// Auth: Bearer JWT (RS256), 8h access + 30d refresh. `AuthInterceptor`
/// already attaches the token; 401-refresh handling belongs here too.
class HttpRemoteApi implements RemoteApi {
  HttpRemoteApi(this._client);

  // ignore: unused_field — used once the endpoints below are implemented.
  final DioClient _client;

  // POST /auth/login
  // body: { "username": "...", "password": "..." }
  // 200 -> { access_token, refresh_token, user: { id, username, full_name,
  //          role, jurisdiction_type, ward_id, municipality_id } }
  // 401 ERR_AUTH_INVALID_CREDENTIALS | 423 ERR_AUTH_ACCOUNT_LOCKED
  @override
  Future<AuthResponse> login(String username, String password) =>
      throw UnimplementedError('Wire to Spring: POST /auth/login');

  // POST /auth/refresh
  // body: { "refresh_token": "..." }
  // 200 -> AuthResponse | 401 ERR_AUTH_SESSION_EXPIRED
  @override
  Future<AuthResponse> refresh(String refreshToken) =>
      throw UnimplementedError('Wire to Spring: POST /auth/refresh');

  // POST /auth/logout (Bearer) — invalidates the refresh token. 204.
  @override
  Future<void> logout() =>
      throw UnimplementedError('Wire to Spring: POST /auth/logout');

  // GET /auth/me (Bearer) — 200 -> UserAccount JSON.
  @override
  Future<UserAccount> me() =>
      throw UnimplementedError('Wire to Spring: GET /auth/me');

  // POST /citizens  (Bearer; role WARD_ADMIN or LOCAL_BODY_ADMIN)
  // body: CitizenCreateRequest — flat plaintext citizen fields + nested
  //       employment_profile / disability_profile / household /
  //       education_record / family_links / gis (architecture §8.4.1).
  // 201 -> CitizenDetail (ward-staff PII view)
  // 409 ERR_DUPLICATE_NID / ERR_DUPLICATE_CITIZENSHIP
  // 422 ERR_MISSING_CONSENT
  @override
  Future<CitizenDetail> createCitizen(CitizenCreateRequest req) =>
      throw UnimplementedError('Wire to Spring: POST /citizens');

  // GET /citizens?search=&sync_status=&ward_id=&page=&size=
  // Jurisdiction-scoped by the caller's JWT. 200 -> page of CitizenSummary.
  @override
  Future<PageResult<CitizenSummary>> listCitizens(CitizenQuery q) =>
      throw UnimplementedError('Wire to Spring: GET /citizens');

  // GET /citizens/{id} — 200 -> CitizenDetail | 404 ERR_CITIZEN_NOT_FOUND.
  @override
  Future<CitizenDetail> getCitizen(String id) =>
      throw UnimplementedError('Wire to Spring: GET /citizens/{id}');

  // PUT /citizens/{id}
  // body: EditRequest { new_values: {...}, reason }
  // Creates an edit_approval with status PENDING_APPROVAL — the citizen row
  // is NOT mutated. 202 -> EditApprovalModel.
  @override
  Future<EditApprovalModel> submitEdit(String id, EditRequest req) =>
      throw UnimplementedError('Wire to Spring: PUT /citizens/{id}');

  // GET /citizens/{id}/eligibility — 200 -> [EligibilityResult].
  @override
  Future<List<EligibilityResultModel>> getEligibility(String id) =>
      throw UnimplementedError(
          'Wire to Spring: GET /citizens/{id}/eligibility');

  // POST /citizens/{id}/eligibility/recalculate (LOCAL_BODY) — 200 -> results.
  @override
  Future<List<EligibilityResultModel>> recalculateEligibility(String id) =>
      throw UnimplementedError(
          'Wire to Spring: POST /citizens/{id}/eligibility/recalculate');

  // GET /citizens/{id}/family — 200 -> [FamilyLink].
  @override
  Future<List<FamilyLinkModel>> getFamily(String id) =>
      throw UnimplementedError('Wire to Spring: GET /citizens/{id}/family');

  // POST /citizens/{id}/family
  // body: FamilyLinkRequest (needs related_citizen_id OR related_name_text)
  // 201 -> FamilyLink (link_status pending until server auto-links by
  // citizenship number). 422 on neither field present.
  @override
  Future<FamilyLinkModel> addFamily(String id, FamilyLinkRequest r) =>
      throw UnimplementedError('Wire to Spring: POST /citizens/{id}/family');

  // GET /edit-approvals?status=PENDING_APPROVAL,CAO_REVIEW (LOCAL_BODY)
  // 200 -> [EditApproval] for the caller's municipality.
  @override
  Future<List<EditApprovalModel>> listEditApprovals() =>
      throw UnimplementedError('Wire to Spring: GET /edit-approvals');

  // POST /edit-approvals/{id}/approve (LOCAL_BODY)
  // 204 | 403 ERR_SELF_APPROVAL (submitter == approver)
  @override
  Future<void> approveEdit(String approvalId) => throw UnimplementedError(
      'Wire to Spring: POST /edit-approvals/{id}/approve');

  // POST /edit-approvals/{id}/reject  body: { "reason": "..." } — 204.
  @override
  Future<void> rejectEdit(String approvalId, String reason) =>
      throw UnimplementedError(
          'Wire to Spring: POST /edit-approvals/{id}/reject');

  // POST /id-cards/initiate (WARD_ADMIN)
  // body: IdCardInitiateRequest { citizen_id, card_type }
  // 201 -> IdCard(INITIATED) | 422 ERR_ID_CARD_NOT_ELIGIBLE
  @override
  Future<IdCardModel> initiateIdCard(IdCardInitiateRequest r) =>
      throw UnimplementedError('Wire to Spring: POST /id-cards/initiate');

  // GET /id-cards?citizen_id= — 200 -> [IdCard], jurisdiction-scoped.
  @override
  Future<List<IdCardModel>> listIdCards({String? citizenId}) =>
      throw UnimplementedError('Wire to Spring: GET /id-cards');

  // POST /id-cards/{id}/approve (LOCAL_BODY)
  // Advances INITIATED → … → APPROVED server-side (PDF via iText 7, QR via
  // ZXing, SMS via Sparrow — all server work). 200 -> IdCard with pdf_url +
  // qr_hash. 409 ERR_INVALID_STATE_TRANSITION.
  @override
  Future<void> approveIdCard(String id) =>
      throw UnimplementedError('Wire to Spring: POST /id-cards/{id}/approve');

  // POST /id-cards/{id}/reject  body: { "reason": "..." } — 204.
  @override
  Future<void> rejectIdCard(String id, String reason) =>
      throw UnimplementedError('Wire to Spring: POST /id-cards/{id}/reject');

  // POST /id-cards/{id}/collect (WARD_ADMIN) — APPROVED → COLLECTED. 204.
  @override
  Future<void> collectIdCard(String id) =>
      throw UnimplementedError('Wire to Spring: POST /id-cards/{id}/collect');

  // POST /id-cards/{id}/revoke (LOCAL_BODY)  body: { "reason": "..." } — 204.
  @override
  Future<void> revokeIdCard(String id, String reason) =>
      throw UnimplementedError('Wire to Spring: POST /id-cards/{id}/revoke');

  // POST /grievances
  // body: GrievanceRequest { citizen_id, category, description,
  //       attachment_urls? }
  // 201 -> Grievance with server tracking_code (GRV-YYYY-NNNNNN), RECEIVED.
  @override
  Future<GrievanceModel> fileGrievance(GrievanceRequest r) =>
      throw UnimplementedError('Wire to Spring: POST /grievances');

  // GET /grievances?status=&page= — 200 -> page, jurisdiction-scoped.
  @override
  Future<PageResult<GrievanceModel>> listGrievances(GrievanceQuery q) =>
      throw UnimplementedError('Wire to Spring: GET /grievances');

  // GET /grievances/track/{code} — PUBLIC (no Bearer). 200 | 404.
  @override
  Future<GrievanceModel> trackGrievance(String trackingCode) =>
      throw UnimplementedError('Wire to Spring: GET /grievances/track/{code}');

  // POST /grievances/{id}/reopen — within 30 days of closure.
  // 204 | 409 ERR_GRIEVANCE_REOPEN_WINDOW
  @override
  Future<void> reopenGrievance(String id) =>
      throw UnimplementedError('Wire to Spring: POST /grievances/{id}/reopen');

  // POST /sync/submit  (IDEMPOTENT on batch_id)
  // body: SyncBatchRequest { batch_id, device_id, submitted_by,
  //       records: [{ local_record_id, version_number, data }] }
  // 202 -> { batch_id, already_processed: false } (queued for processing)
  // 200 -> { batch_id, already_processed: true } (batch UUID seen before —
  //        retry after timeout; treat as success, do NOT resubmit records)
  @override
  Future<SyncSubmitResponse> submitBatch(SyncBatchRequest r) =>
      throw UnimplementedError('Wire to Spring: POST /sync/submit');

  // GET /sync/batch/{id}/status
  // 200 -> { batch_id, status: PROCESSING|COMPLETED|FAILED, results: [
  //   { local_record_id, accepted, server_id?, new_version_number?,
  //     conflict_id? } ] }
  // Poll until status != PROCESSING.
  @override
  Future<SyncBatchStatusDto> getBatchStatus(String batchId) =>
      throw UnimplementedError('Wire to Spring: GET /sync/batch/{id}/status');

  // GET /sync/conflicts (LOCAL_BODY) — 200 -> [SyncConflict] PENDING_REVIEW.
  @override
  Future<List<SyncConflictModel>> listConflicts() =>
      throw UnimplementedError('Wire to Spring: GET /sync/conflicts');

  // POST /sync/conflicts/{id}/resolve (LOCAL_BODY)
  // body: { resolution: RESOLVED_SERVER|RESOLVED_DEVICE|RESOLVED_MERGE,
  //         merged_values?: {...} } — 204.
  @override
  Future<void> resolveConflict(String id, ConflictResolutionRequest res) =>
      throw UnimplementedError(
          'Wire to Spring: POST /sync/conflicts/{id}/resolve');

  // POST /benefits/disburse (LOCAL_BODY)
  // body: DisbursementRequest — 201.
  @override
  Future<void> disburse(DisbursementRequest r) =>
      throw UnimplementedError('Wire to Spring: POST /benefits/disburse');

  // GET /benefits/disbursements?citizen_id= — 200 -> [BenefitDisbursement].
  @override
  Future<List<BenefitDisbursementModel>> listDisbursements(
          {String? citizenId}) =>
      throw UnimplementedError('Wire to Spring: GET /benefits/disbursements');

  // GET /wards/{id}/analytics (Bearer)
  // WARD_ADMIN: id must equal the caller's own ward_id.
  // LOCAL_BODY_ADMIN: any ward within the caller's municipality_id.
  // 200 -> WardAnalytics { ward_id, ward_no, total_citizens, sex_breakdown,
  //        age_band_breakdown, sync_status_breakdown, employment_breakdown,
  //        education_breakdown, disability_count, disability_type_breakdown,
  //        house_type_breakdown, electricity_breakdown, water_source_breakdown,
  //        sanitation_breakdown, internet_access_breakdown,
  //        eligible_benefit_counts, total_disbursed_npr,
  //        id_card_status_breakdown, grievance_status_breakdown,
  //        facilities: [{ name, name_np, category }] }
  //        Likely a materialized/cached rollup server-side rather than a
  //        live join, given the fan-out across satellite tables.
  // 403 ERR_FORBIDDEN_JURISDICTION (ward outside caller's scope)
  @override
  Future<WardAnalyticsModel> getWardAnalytics(String wardId) =>
      throw UnimplementedError('Wire to Spring: GET /wards/{id}/analytics');
}
