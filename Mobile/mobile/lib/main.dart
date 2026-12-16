import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/di.dart';
import 'app/theme_controller.dart';
import 'features/auth/presentation/auth_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupDi();
  // Restore the saved session before the first frame so the router can decide correctly.
  // (Without this, any refresh on web drops the user back to the login screen.)
  await sl<AuthCubit>().restore();
  // The saved light/dark choice, before the first frame so the app never flashes the wrong theme.
  await sl<ThemeController>().load();
  // Screenshots only: when built with --dart-define=DEV_LOGIN_EMAIL=... the app signs in by itself.
  // On a normal build the value is empty, so this line does nothing.
  const devEmail = String.fromEnvironment('DEV_LOGIN_EMAIL');
  if (devEmail.isNotEmpty && sl<AuthCubit>().state.status != AuthStatus.authenticated) {
    await sl<AuthCubit>().login(devEmail, const String.fromEnvironment('DEV_LOGIN_PASSWORD'));
  }
  runApp(const HomeFixApp());
}
