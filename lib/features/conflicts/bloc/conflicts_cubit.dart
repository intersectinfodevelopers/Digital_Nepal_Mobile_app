import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/enums.dart';
import '../../../core/error/failures.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../data/datasources/remote/remote_api.dart';
import '../../../data/dto/api_dtos.dart';
import '../../../data/models/workflow_models.dart';

sealed class ConflictsState extends Equatable {
  const ConflictsState();

  @override
  List<Object?> get props => const [];
}

class ConflictsLoading extends ConflictsState {
  const ConflictsLoading();
}

class ConflictsLoaded extends ConflictsState {
  const ConflictsLoaded(this.conflicts, {this.notice});

  final List<SyncConflictModel> conflicts;
  final String? notice;

  @override
  List<Object?> get props => [conflicts, notice];
}

class ConflictsError extends ConflictsState {
  const ConflictsError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Sync-conflict review queue (Local Body, §10.9). Resolving clears the
/// citizen's `conflict` status on-device (the mock applies the chosen copy).
class ConflictsCubit extends Cubit<ConflictsState> {
  ConflictsCubit(this._api) : super(const ConflictsLoading());

  final RemoteApi _api;

  Future<void> load() async {
    try {
      emit(ConflictsLoaded(await _api.listConflicts()));
    } on AppFailure catch (f) {
      emit(ConflictsError(f.message));
    }
  }

  Future<void> resolve(
    String conflictId,
    ConflictResolution resolution, {
    Map<String, dynamic>? mergedValues,
  }) async {
    try {
      await _api.resolveConflict(
        conflictId,
        ConflictResolutionRequest(
            resolution: resolution, mergedValues: mergedValues),
      );
      SyncEngine.instance.notifyQueueChanged();
      emit(ConflictsLoaded(
        await _api.listConflicts(),
        notice: 'Conflict resolved — ${resolution.label.toLowerCase()}.',
      ));
    } on AppFailure catch (f) {
      emit(ConflictsLoaded(
        state is ConflictsLoaded
            ? (state as ConflictsLoaded).conflicts
            : const [],
        notice: f.message,
      ));
    }
  }
}
