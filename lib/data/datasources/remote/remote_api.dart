import '../../dto/api_dtos.dart';
import '../../models/citizen_models.dart';
import '../../models/user_account.dart';
import '../../models/ward_analytics.dart';
import '../../models/workflow_models.dart';

/// THE seam between the app and the (future) Java Spring Boot backend.
///
/// Every repository depends on this interface only. Today the DI container
/// binds [MockRemoteApi] (dummy data + local SQLite echo); when the real API
/// is ready, flip `kUseMockApi` in `core/di/injection.dart` and the same
/// blocs/screens run against `HttpRemoteApi` unchanged.
abstract class RemoteApi {
  // ---- Auth ----
  Future<AuthResponse> login(String username, String password);
  Future<AuthResponse> refresh(String refreshToken);
  Future<void> logout();
  Future<UserAccount> me();

  // ---- Citizens ----
  Future<CitizenDetail> createCitizen(CitizenCreateRequest req);
  Future<PageResult<CitizenSummary>> listCitizens(CitizenQuery q);
  Future<CitizenDetail> getCitizen(String id);
  Future<EditApprovalModel> submitEdit(String id, EditRequest req);
  Future<List<EligibilityResultModel>> getEligibility(String id);
  Future<List<EligibilityResultModel>> recalculateEligibility(String id);
  Future<List<FamilyLinkModel>> getFamily(String id);
  Future<FamilyLinkModel> addFamily(String id, FamilyLinkRequest r);

  // ---- Edit approvals (Local Body) ----
  Future<List<EditApprovalModel>> listEditApprovals();
  Future<void> approveEdit(String approvalId);
  Future<void> rejectEdit(String approvalId, String reason);

  // ---- ID cards ----
  Future<IdCardModel> initiateIdCard(IdCardInitiateRequest r);
  Future<List<IdCardModel>> listIdCards({String? citizenId});
  Future<void> approveIdCard(String id);
  Future<void> rejectIdCard(String id, String reason);
  Future<void> collectIdCard(String id);
  Future<void> revokeIdCard(String id, String reason);

  // ---- Grievances ----
  Future<GrievanceModel> fileGrievance(GrievanceRequest r);
  Future<PageResult<GrievanceModel>> listGrievances(GrievanceQuery q);
  Future<GrievanceModel> trackGrievance(String trackingCode);
  Future<void> reopenGrievance(String id);

  // ---- Offline sync ----
  Future<SyncSubmitResponse> submitBatch(SyncBatchRequest r);
  Future<SyncBatchStatusDto> getBatchStatus(String batchId);
  Future<List<SyncConflictModel>> listConflicts();
  Future<void> resolveConflict(String id, ConflictResolutionRequest res);

  // ---- Benefits ----
  Future<void> disburse(DisbursementRequest r);
  Future<List<BenefitDisbursementModel>> listDisbursements({String? citizenId});

  // ---- Analytics ----
  /// Full data breakdown for one ward: population, employment, education,
  /// disability, household/infrastructure, benefit eligibility & payouts,
  /// ID-card and grievance status, and the public-facility directory.
  /// WARD_ADMIN may only request their own ward; LOCAL_BODY_ADMIN may
  /// request any ward in their municipality.
  Future<WardAnalyticsModel> getWardAnalytics(String wardId);
}
