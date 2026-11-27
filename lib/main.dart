import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/di/injection.dart';
import 'core/session/session_manager.dart';
import 'core/sync/sync_engine.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  // Restore a previously signed-in session (if any) before the first route
  // is built, so the router's role guard and the splash screen's redirect
  // both see the real signed-in/signed-out state from frame one — never a
  // transient "looks logged out" gap that would bounce a valid session to
  // the login screen.
  await getIt<SessionManager>().restoreSession();
  // Touch the engine so the connectivity listener is live from launch —
  // pending offline records sync automatically as soon as the device is
  // back online (doc §4.2), even if the user never opens the queue screen.
  SyncEngine.instance;
  runApp(const App());
}
