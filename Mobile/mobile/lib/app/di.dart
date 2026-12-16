import 'package:data_shared/data_shared.dart';
import 'package:domain_shared/domain_shared.dart';
import 'package:get_it/get_it.dart';

import '../features/auth/presentation/auth_cubit.dart';
import 'theme_controller.dart';

final sl = GetIt.instance;

/// Dependencies are registered here. When the API is ready, swap MockBackend for RemoteRequestRepository
/// (and add a real AuthRepository implementation in data_shared).
/// The .NET API base address. Change it without touching code:
/// flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5080
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:5080');

/// To go back to mock data: --dart-define=USE_MOCK=true
const useMockBackend = bool.fromEnvironment('USE_MOCK');

Future<void> setupDi({bool? useMock}) async {
  // reset() returns a Future. It must be awaited, otherwise it wipes the registrations after we register them.
  await sl.reset();
  if (useMock ?? useMockBackend) {
    final mock = MockBackend();
    sl.registerSingleton<AuthRepository>(mock);
    sl.registerSingleton<RequestRepository>(mock);
    sl.registerSingleton<ProfileRepository>(mock);
    sl.registerSingleton<SettingsRepository>(mock);
    sl.registerSingleton<TechnicianRepository>(mock);
  } else {
    final api = RemoteBackend(baseUrl: apiBaseUrl);
    sl.registerSingleton<AuthRepository>(api);
    sl.registerSingleton<RequestRepository>(api);
    sl.registerSingleton<ProfileRepository>(api);
    sl.registerSingleton<SettingsRepository>(api);
    sl.registerSingleton<TechnicianRepository>(api);
  }
  sl.registerSingleton<AuthCubit>(AuthCubit(sl()));
  sl.registerSingleton<ThemeController>(ThemeController());
}
