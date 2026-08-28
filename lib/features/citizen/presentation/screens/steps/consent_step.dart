import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/labeled_dropdown.dart';
import '../../../../../shared/widgets/selectable_option_tile.dart';
import '../../../domain/entities/registration_draft.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Step 1 — Informed consent (doc §7.2 step 2, Privacy Act 2018).
///
/// The statement is read aloud to the citizen; the operator records the
/// channel and confirms. The recorded timestamp becomes consent_recorded_at.
class ConsentStep extends StatelessWidget {
  const ConsentStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  static const String _statementEn =
      'Your information is being collected by your Ward Office for citizen '
      'registration, benefit eligibility, and municipal planning under the '
      'Local Government Operation Act 2074. Your data is encrypted, is never '
      'sold or shared with private entities, and you may view, correct, or '
      'withdraw optional information at any time under the Individual Privacy '
      'Act 2018. GPS location and health details are optional and refusing '
      'them does not affect your ID card or benefits.';

  @override
  Widget build(BuildContext context) {
    final consent = controller.draft.consent;
    return FormSectionCard(
      title: 'Citizen Consent',
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: const Text(
            _statementEn,
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Read the statement above aloud to the citizen in Nepali before '
          'continuing.',
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 18),
        LabeledDropdown<ConsentChannel>(
          label: 'Consent Channel',
          hint: 'How was consent collected?',
          items: ConsentChannel.values,
          itemLabel: (c) => c.label,
          value: consent.channel,
          onChanged: controller.setConsentChannel,
        ),
        const SizedBox(height: 18),
        SelectableOptionTile(
          label: 'The citizen has understood and given consent',
          selected: consent.accepted,
          onTap: () => controller.setConsentAccepted(!consent.accepted),
        ),
        if (consent.accepted && consent.recordedAt != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.verified_outlined,
                  size: 16, color: AppColors.success),
              const SizedBox(width: 6),
              Text(
                'Consent recorded at '
                '${TimeOfDay.fromDateTime(consent.recordedAt!).format(context)}',
                style:
                    const TextStyle(color: AppColors.success, fontSize: 12.5),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
