import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:ui_kit/ui_kit.dart';

import 'di.dart';
import 'router.dart';
import 'theme_controller.dart';

class HomeFixApp extends StatelessWidget {
  const HomeFixApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: sl<ThemeController>(),
        builder: (context, _) => MaterialApp.router(
          title: 'ظبّط',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          // Light is the default even when the phone or browser is in dark mode; the switch decides.
          themeMode: sl<ThemeController>().value,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: buildRouter(),
        ),
      );
}
