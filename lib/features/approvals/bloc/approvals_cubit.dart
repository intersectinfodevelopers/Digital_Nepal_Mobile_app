import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../data/datasources/remote/remote_api.dart';
import '../../../data/models/workflow_models.dart';

sealed class ApprovalsState extends Equatable {
  const ApprovalsState();

  @override
  List<Object?> get props => const [];
}

class ApprovalsLoading extends ApprovalsState {
  const ApprovalsLoading();
}

class ApprovalsLoaded extends ApprovalsState {
  const ApprovalsLoaded(this.approvals, {this.notice});

  final List<EditApprovalModel> approvals;

  /// One-shot feedback (success or failure of the last action).
  final String? notice;

  @override
  List<Object?> get props => [approvals, notice];
}

class ApprovalsError extends ApprovalsState {
  const ApprovalsError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Edit-approval queue (Local Body, §10.4). Approve applies the proposal to
/// the citizen (server-side); reject requires a reason. Self-approval is
/// rejected by the API (ERR_SELF_APPROVAL) and also disabled in the UI.
class ApprovalsCubit extends Cubit<ApprovalsState> {
  ApprovalsCubit(this._api) : super(const ApprovalsLoading());

  final RemoteApi _api;

  Future<void> load() async {
    try {
      emit(ApprovalsLoaded(await _api.listEditApprovals()));
    } on AppFailure catch (f) {
      emit(ApprovalsError(f.message));
    }
  }

  Future<void> approve(String approvalId) =>
      _act(() => _api.approveEdit(approvalId), 'Edit approved and applied.');

  Future<void> reject(String approvalId, String reason) =>
      _act(() => _api.rejectEdit(approvalId, reason), 'Edit rejected.');

  Future<void> _act(Future<void> Function() action, String success) async {
    try {
      await action();
      emit(ApprovalsLoaded(await _api.listEditApprovals(), notice: success));
    } on AppFailure catch (f) {
      emit(ApprovalsLoaded(
        state is ApprovalsLoaded
            ? (state as ApprovalsLoaded).approvals
            : const [],
        notice: f.message,
      ));
    }
  }
}
