import 'package:flutter/material.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    const router = AppRouter();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Platform Mobile',
      theme: AppTheme.lightTheme,
      onGenerateRoute: router.onGenerateRoute,
      initialRoute: AppRouter.homeRoute,
    );
  }
}
