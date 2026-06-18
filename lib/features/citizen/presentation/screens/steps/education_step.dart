import 'package:flutter/material.dart';

import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/labeled_dropdown.dart';
import '../../../../../shared/widgets/labeled_text_field.dart';
import '../../../domain/entities/registration_draft.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Step 3 — Education Details (two grouped panels).
class EducationStep extends StatelessWidget {
  const EducationStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    return Column(
      children: [
        FormSectionCard(
          title: 'Level & Status',
          children: [
            LabeledDropdown<EducationLevel>(
              label: 'Education Level',
              hint: 'Select Education Level',
              items: EducationLevel.values,
              itemLabel: (l) => l.label,
              value: draft.educationLevel,
              onChanged: controller.setEducationLevel,
            ),
            const SizedBox(height: 18),
            LabeledDropdown<EducationStatus>(
              label: 'Education Status',
              hint: 'Current Status',
              items: EducationStatus.values,
              itemLabel: (s) => s.label,
              value: draft.educationStatus,
              onChanged: controller.setEducationStatus,
            ),
          ],
        ),
        const SizedBox(height: 16),
        FormSectionCard(
          title: 'Provider Details',
          children: [
            LabeledTextField(
              label: 'Institution',
              hint: 'Full name of University/College',
              initialValue: draft.institution,
              textInputAction: TextInputAction.next,
              onChanged: controller.setInstitution,
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Study Location',
              hint: 'City, Country',
              initialValue: draft.studyLocation,
              onChanged: controller.setStudyLocation,
              suffixIcon: const Icon(Icons.location_on_outlined, size: 20),
            ),
          ],
        ),
      ],
    );
  }
}
