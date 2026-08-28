import 'package:get_it/get_it.dart';

import '../../data/datasources/local/seed_loader.dart';
import '../../data/datasources/remote/http_remote_api.dart';
import '../../data/datasources/remote/mock_remote_api.dart';
import '../../data/datasources/remote/remote_api.dart';
import '../network/dio_client.dart';
import '../session/session_manager.dart';

/// THE mock↔real switch. Flip to `false` when the Java Spring API is
/// provisioned (and set `ApiEndpoints.baseUrl`); nothing else changes.
const bool kUseMockApi = true;

final GetIt getIt = GetIt.instance;

/// Registers every cross-feature singleton. Call once from `main()` before
/// `runApp`.
void configureDependencies() {
  if (getIt.isRegistered<RemoteApi>()) return;

  getIt.registerLazySingleton<SessionManager>(SessionManager.new);
  getIt.registerLazySingleton<DioClient>(DioClient.new);
  getIt.registerLazySingleton<SeedLoader>(SeedLoader.new);

  getIt.registerLazySingleton<RemoteApi>(
    () => kUseMockApi
        ? MockRemoteApi(
            session: getIt<SessionManager>(),
            seedLoader: getIt<SeedLoader>(),
          )
        : HttpRemoteApi(getIt<DioClient>()),
  );
}
