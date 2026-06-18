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
      scrollBehavior: const _ClampedScrollBehavior(),
      onGenerateRoute: router.onGenerateRoute,
      initialRoute: AppRouter.splashRoute,
    );
  }
}

/// App-wide scroll behaviour that clamps overscroll instead of letting lists
/// stretch or bounce — keeps the dashboard from feeling "too flexible".
class _ClampedScrollBehavior extends MaterialScrollBehavior {
  const _ClampedScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Drop the stretch/glow indicator entirely.
    return child;
  }
}
