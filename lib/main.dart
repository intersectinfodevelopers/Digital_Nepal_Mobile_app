import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/di/injection.dart';
import 'core/sync/sync_engine.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  // Touch the engine so the connectivity listener is live from launch —
  // pending offline records sync automatically as soon as the device is
  // back online (doc §4.2), even if the user never opens the queue screen.
  SyncEngine.instance;
  runApp(const App());
}
