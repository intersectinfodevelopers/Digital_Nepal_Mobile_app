import 'package:flutter/material.dart';

import '../../app/router/app_router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/enums.dart';
import '../../core/di/injection.dart';
import '../../core/session/session_manager.dart';
import '../../data/datasources/local/reference_data_service.dart';
import '../../data/datasources/remote/remote_api.dart';
import '../../data/models/user_account.dart';
import '../../shared/widgets/form_section_card.dart';
import '../../shared/widgets/primary_button.dart';

/// Profile tab — the signed-in operator's account and sign-out.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Future<void> _logout(BuildContext context) async {
    try {
      await getIt<RemoteApi>().logout();
    } finally {
      await getIt<SessionManager>().signOut();
      if (context.mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
            AppRouter.loginRoute, (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = getIt<SessionManager>().currentUser;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Text(
            'Profile',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.navy.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.person, size: 44, color: AppColors.navy),
            ),
          ),
          const SizedBox(height: 20),
          FormSectionCard(
            title: 'Account',
            children: [
              _row('Name', user?.fullName ?? '—'),
              _row('Username', user?.username ?? '—'),
              _row('Role', user?.role.label ?? '—'),
              _JurisdictionRow(user: user),
            ],
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Sign Out',
            onPressed: () => _logout(context),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}

/// "Jurisdiction" row: resolves the raw ward_id/municipality_id on the
/// account into "Ward N, Municipality Name" instead of showing internal ids.
class _JurisdictionRow extends StatelessWidget {
  const _JurisdictionRow({required this.user});

  final UserAccount? user;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _resolve(),
      builder: (context, snapshot) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              const SizedBox(
                width: 110,
                child: Text('Jurisdiction',
                    style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ),
              Expanded(
                child: Text(snapshot.data ?? '—',
                    style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<String> _resolve() async {
    if (user == null) return '—';
    final reference = ReferenceDataService();
    final municipality = await reference.municipalityName(user!.municipalityId);
    final wardNo = await reference.wardNumber(user!.wardId);
    return switch (user!.role) {
      UserRole.wardAdmin when wardNo != null && municipality != null =>
        'Ward $wardNo, $municipality',
      UserRole.wardAdmin when wardNo != null => 'Ward $wardNo',
      _ when municipality != null => municipality,
      _ => '—',
    };
  }
}
