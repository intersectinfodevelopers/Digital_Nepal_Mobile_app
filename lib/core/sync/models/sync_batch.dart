/// Outcome of one sync attempt, mirrored on the server's sync_batch row.
class SyncBatchResult {
  const SyncBatchResult({
    required this.batchId,
    required this.submitted,
    required this.succeeded,
    required this.failed,
    this.conflicts = 0,
  });

  final String batchId;
  final int submitted;
  final int succeeded;
  final int failed;

  /// Records the server flagged as version conflicts — they stay on-device
  /// as `sync_status='conflict'` until a Local Body Admin resolves them.
  final int conflicts;

  bool get hasFailures => failed > 0;
  bool get hasConflicts => conflicts > 0;
}
