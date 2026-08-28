import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/labeled_text_field.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Step 3 — Family Tree, MVP basic links (doc §13.1: parents + spouse).
///
/// Citizenship numbers let the server auto-link relatives when they register
/// (family_link.related_citizenship_no). All fields optional.
class FamilyStep extends StatelessWidget {
  const FamilyStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  @override
  Widget build(BuildContext context) {
    final family = controller.draft.family;
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'Family links are used to prevent duplicate household benefits and '
            'are matched automatically when relatives register. Leave blank if '
            'unknown.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
        FormSectionCard(
          title: 'Father',
          children: [
            LabeledTextField(
              label: 'Full Name',
              hint: 'Father\'s name',
              initialValue: family.fatherName,
              onChanged: (v) =>
                  controller.updateFamily((f) => f.copyWith(fatherName: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Citizenship Number',
              hint: 'If available',
              initialValue: family.fatherCitizenshipNo,
              onChanged: (v) => controller
                  .updateFamily((f) => f.copyWith(fatherCitizenshipNo: v)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FormSectionCard(
          title: 'Mother',
          children: [
            LabeledTextField(
              label: 'Full Name',
              hint: 'Mother\'s name',
              initialValue: family.motherName,
              onChanged: (v) =>
                  controller.updateFamily((f) => f.copyWith(motherName: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Citizenship Number',
              hint: 'If available',
              initialValue: family.motherCitizenshipNo,
              onChanged: (v) => controller
                  .updateFamily((f) => f.copyWith(motherCitizenshipNo: v)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FormSectionCard(
          title: 'Spouse (if married)',
          children: [
            LabeledTextField(
              label: 'Full Name',
              hint: 'Spouse\'s name',
              initialValue: family.spouseName,
              onChanged: (v) =>
                  controller.updateFamily((f) => f.copyWith(spouseName: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Citizenship Number',
              hint: 'If available',
              initialValue: family.spouseCitizenshipNo,
              onChanged: (v) => controller
                  .updateFamily((f) => f.copyWith(spouseCitizenshipNo: v)),
            ),
          ],
        ),
      ],
    );
  }
}
