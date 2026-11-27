import 'package:flutter/material.dart';

import '../../core/di/injection.dart';
import '../../core/session/session_manager.dart';
import '../../data/models/user_account.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/citizen/presentation/screens/citizen_registration_screen.dart';
import '../../features/citizen/presentation/screens/sync_queue_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/shell/web_placeholder_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';

/// Central router + role-based access guard (RBAC).
///
/// There are two "dashboard buckets", matching the two mobile-app roles vs.
/// the two web-only roles (§11 of the build brief):
///  - WARD_ADMIN and LOCAL_BODY_ADMIN share [homeRoute] — the same
///    [DashboardScreen], whose tabs (Map, Services, Citizen detail actions,
///    jurisdiction scoping) already render different content per role. This
///    mirrors how a single web route can render role-specific content.
///  - PROVINCE_ADMIN and CENTRAL_ADMIN share [webPlaceholderRoute] — their
///    real dashboards are the separate web app; this app only tells them so.
///
/// The guard below is what actually enforces RBAC: every protected route is
/// checked against the live [SessionManager] state *before* the screen is
/// built, so there is no code path — deep link, stale back-stack entry, a
/// future bug that calls `pushNamed` with the wrong route — that renders a
/// role's screen to a user who shouldn't see it. An unauthorized attempt is
/// silently redirected to whichever screen the caller IS allowed to see
/// (their own dashboard if signed in, the login screen if not) rather than
/// showing an error page, matching typical mobile UX.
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

  /// Routes that only WARD_ADMIN / LOCAL_BODY_ADMIN (the field-tool roles)
  /// may open.
  static const Set<String> _mobileRoleRoutes = {
    homeRoute,
    registerCitizenRoute,
    syncQueueRoute,
  };

  /// Pre-authentication screens — always reachable when signed out, and
  /// redirected away from when a session already exists (no reason to show
  /// the login form to someone who's already logged in).
  static const Set<String> _preAuthRoutes = {loginRoute, splashRoute};

  Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final name = settings.name;
    final user = getIt<SessionManager>().currentUser;

    final guarded = _applyGuard(name, user);
    if (guarded != null) return guarded;

    switch (name) {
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

  /// Returns a redirect [Route] when [name] isn't allowed for [user], or
  /// `null` when the requested route may proceed unguarded.
  Route<dynamic>? _applyGuard(String? name, UserAccount? user) {
    // Already signed in: skip the pre-auth screens, land on the right
    // dashboard instead (typing /login back in doesn't show the form again).
    if (user != null && _preAuthRoutes.contains(name)) {
      return _redirectTo(
          user.isMobileRole ? homeRoute : webPlaceholderRoute);
    }

    if (_mobileRoleRoutes.contains(name)) {
      if (user == null) return _redirectTo(loginRoute);
      if (!user.isMobileRole) return _redirectTo(webPlaceholderRoute);
    }

    if (name == webPlaceholderRoute) {
      if (user == null) return _redirectTo(loginRoute);
      if (user.isMobileRole) return _redirectTo(homeRoute);
    }

    return null;
  }

  Route<dynamic> _redirectTo(String routeName) {
    final builder = switch (routeName) {
      loginRoute => (BuildContext _) => const LoginScreen(),
      homeRoute => (BuildContext _) => const DashboardScreen(),
      webPlaceholderRoute => (BuildContext _) => const WebPlaceholderScreen(),
      _ => (BuildContext _) => const LoginScreen(),
    };
    return MaterialPageRoute<void>(
      settings: RouteSettings(name: routeName),
      builder: builder,
    );
  }
}
