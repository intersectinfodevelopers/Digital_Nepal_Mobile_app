import 'package:flutter/material.dart';

import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/labeled_dropdown.dart';
import '../../../../../shared/widgets/labeled_text_field.dart';
import '../../../../../shared/widgets/selectable_option_tile.dart';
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
            // education_location_check (§14): abroad ⇒ country required,
            // local ⇒ study ward required (skipped for NO_FORMAL).
            if (draft.educationLevel != null &&
                draft.educationLevel != EducationLevel.noFormal) ...[
              const SizedBox(height: 14),
              SelectableOptionTile(
                label: 'Studied / studying abroad',
                selected: draft.studyAbroad,
                onTap: () => controller.setStudyAbroad(!draft.studyAbroad),
              ),
              const SizedBox(height: 14),
              if (draft.studyAbroad)
                LabeledTextField(
                  label: 'Country of Study',
                  hint: 'e.g. India',
                  initialValue: draft.abroadCountry,
                  onChanged: controller.setAbroadCountry,
                )
              else
                LabeledTextField(
                  label: 'Study Ward',
                  hint: 'Ward where the citizen studied, e.g. 1',
                  initialValue: draft.studyLocationWard,
                  onChanged: controller.setStudyLocationWard,
                ),
            ],
          ],
        ),
      ],
    );
  }
}
