import 'package:flutter/material.dart';

class AppRouter {
  const AppRouter();

  static const String homeRoute = '/';

  Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const _HomeScreen(),
    );
  }
}

class _HomeScreen extends StatelessWidget {
  const _HomeScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Platform Mobile'),
      ),
    );
  }
}
