import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Watches device connectivity and exposes it as a simple online/offline
/// boolean stream — the signal that flips the dashboard between its online and
/// offline views and wakes the sync engine (doc §4.2: "a background isolate
/// monitors connectivity and triggers the sync batch when connection is
/// restored").
///
/// Singleton so every listener shares one plugin subscription.
class ConnectivityMonitor {
  ConnectivityMonitor._();

  static final ConnectivityMonitor instance = ConnectivityMonitor._();

  /// Testing switch: set to `true` to force the whole app into offline mode
  /// regardless of real connectivity (offline dashboard, offline submission
  /// path, no auto-sync). Set back to `false` for normal behaviour.
  static const bool debugForceOffline = false;

  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _isOnline = false;
  bool _started = false;

  bool get isOnline => _isOnline;

  /// Broadcast stream of online/offline transitions. Emits the current state
  /// to each new listener first, then deduplicated changes.
  Stream<bool> get changes async* {
    _ensureStarted();
    yield _isOnline;
    yield* _controller.stream;
  }

  void _ensureStarted() {
    if (_started) return;
    _started = true;
    _connectivity.checkConnectivity().then(_update);
    _subscription = _connectivity.onConnectivityChanged.listen(_update);
  }

  void _update(List<ConnectivityResult> results) {
    final bool online =
        !debugForceOffline && results.any((r) => r != ConnectivityResult.none);
    if (online != _isOnline) {
      _isOnline = online;
      _controller.add(online);
    }
  }

  /// One-shot check used before deciding online vs. offline submission.
  Future<bool> checkNow() async {
    final results = await _connectivity.checkConnectivity();
    _update(results);
    return _isOnline;
  }

  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}
