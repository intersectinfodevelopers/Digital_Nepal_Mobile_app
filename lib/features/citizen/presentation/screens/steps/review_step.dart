import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../shared/widgets/form_section_card.dart';
import '../../../domain/entities/registration_draft.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Final step — read-back of every captured module before submission
/// (doc §7.2 step 10 confirmation).
class ReviewStep extends StatelessWidget {
  const ReviewStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    final identity = draft.identity;

    String date(DateTime? d) => d == null
        ? '—'
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    return Column(
      children: [
        FormSectionCard(
          title: 'Review & Submit',
          children: [
            _row('Name (EN)', identity.nameEn),
            _row('Name (NP)', identity.nameNp),
            _row('Citizenship No.', identity.citizenshipNo),
            _row('NID', identity.nid.isEmpty ? '—' : identity.nid),
            _row('Date of Birth', date(identity.dob)),
            _row('Sex', identity.sex?.label ?? '—'),
            _row('Phone', identity.phone.isEmpty ? '—' : identity.phone),
            _row('Consent', draft.consent.channel?.label ?? '—'),
            const Divider(height: 24, color: AppColors.border),
            _row('Employment', draft.employment.category?.label ?? '—'),
            _row('Income Band', draft.employment.incomeBand?.label ?? '—'),
            _row('Education', draft.educationLevel?.label ?? '—'),
            _row(
              'Disability',
              draft.hasDisability
                  ? '${draft.disabilityType?.label ?? '—'} (Level ${draft.severityLevel})'
                  : 'None',
            ),
            _row('House', draft.household.houseType?.label ?? '—'),
            _row('Photo', draft.photoCaptured ? 'Captured ✓' : 'Missing'),
            _row(
              'GPS',
              draft.hasLocation
                  ? '${draft.latitude!.toStringAsFixed(5)}, ${draft.longitude!.toStringAsFixed(5)}'
                  : 'Not captured (optional)',
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.navy.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.navy.withValues(alpha: 0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: AppColors.navy),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'If the device is offline the record is stored securely on '
                  'this device and synced automatically when a connection is '
                  'available.',
                  style: TextStyle(color: AppColors.navy, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
