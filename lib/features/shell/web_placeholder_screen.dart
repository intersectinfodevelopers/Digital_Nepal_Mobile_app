import 'package:flutter/material.dart';

import '../../app/router/app_router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/di/injection.dart';
import '../../core/session/session_manager.dart';
import '../../shared/widgets/primary_button.dart';

/// Landing screen for PROVINCE_ADMIN / CENTRAL_ADMIN sign-ins — analytics
/// dashboards are the Next.js web app, not this field tool (§11).
class WebPlaceholderScreen extends StatelessWidget {
  const WebPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = getIt<SessionManager>().currentUser;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.desktop_windows_outlined,
                  size: 56, color: AppColors.navy),
              const SizedBox(height: 20),
              Text(
                'Hello, ${user?.fullName ?? ''}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (user != null) ...[
                const SizedBox(height: 4),
                Text(
                  user.role.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Text(
                'Province and central analytics live in the Digital Nepal web '
                'dashboard. This mobile app is for ward and local-body field '
                'work.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, fontSize: 14),
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Back to Sign In',
                onPressed: () async {
                  await getIt<SessionManager>().signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRouter.loginRoute, (route) => false);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
