import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/session/session_manager.dart';
import '../../../../shared/widgets/flag_badge.dart';
import '../widgets/dotted_spinner.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Move on to the app once the splash has been shown. `main()` already
    // awaited SessionManager.restoreSession() before runApp, so a
    // previously signed-in user goes straight to their own dashboard
    // instead of being forced through the login screen again.
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      final user = getIt<SessionManager>().currentUser;
      final destination = user == null
          ? AppRouter.loginRoute
          : (user.isMobileRole
              ? AppRouter.homeRoute
              : AppRouter.webPlaceholderRoute);
      Navigator.of(context).pushReplacementNamed(destination);
    });
  }

  @override
  Widget build(BuildContext context) {
    const double cardSize = 168;

    return Scaffold(
      backgroundColor: AppColors.white,
      // Size everything from the real available height (not the full screen),
      // so system insets can't push the footer past the bottom edge.
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double headerHeight = constraints.maxHeight * 0.35;
          // Both children are positioned, so the Stack expands to fill the
          // available space instead of collapsing to the header's height.
          return Stack(
            children: [
              // Curved navy header.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: headerHeight,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                  ),
                ),
              ),

              // Foreground content. A single Expanded absorbs the vertical
              // slack so the layout stays centred without ever overflowing.
              Positioned.fill(
                child: Column(
                  children: [
                    // Card straddles the navy/white boundary.
                    SizedBox(height: headerHeight - cardSize * 0.55),
                    const FlagBadge(size: cardSize),
                    const SizedBox(height: 36),
                    const Text(
                      'Digital Nepal',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        'Empowering citizens through digital accessibility.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Center(child: DottedSpinner(size: 56)),
                    ),
                    const Text(
                      'app version 1.0.0',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '© Intersect Info Developers',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 44),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
