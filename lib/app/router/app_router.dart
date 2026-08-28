import 'package:flutter/material.dart';

import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/citizen/presentation/screens/citizen_registration_screen.dart';
import '../../features/citizen/presentation/screens/sync_queue_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/shell/web_placeholder_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';

class AppRouter {
  const AppRouter();

  static const String splashRoute = '/';
  static const String loginRoute = '/login';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String homeRoute = '/home';
  static const String otpRoute = '/verify-otp';
  static const String registerCitizenRoute = '/citizen/register';
  static const String syncQueueRoute = '/citizen/sync-queue';
  static const String webPlaceholderRoute = '/web-placeholder';

  Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case loginRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const LoginScreen(),
        );
      case forgotPasswordRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ForgotPasswordScreen(),
        );
      case homeRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const DashboardScreen(),
        );
      case otpRoute:
        final args =
            settings.arguments is OtpArgs ? settings.arguments as OtpArgs : null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => OtpVerificationScreen(args: args ?? const OtpArgs()),
        );
      case registerCitizenRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const CitizenRegistrationScreen(),
        );
      case syncQueueRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SyncQueueScreen(),
        );
      case webPlaceholderRoute:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const WebPlaceholderScreen(),
        );
      case splashRoute:
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SplashScreen(),
        );
    }
  }
}
