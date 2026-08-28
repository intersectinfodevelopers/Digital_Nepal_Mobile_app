import 'package:flutter/material.dart';

import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/labeled_dropdown.dart';
import '../../../../../shared/widgets/labeled_text_field.dart';
import '../../../../../shared/widgets/selectable_option_tile.dart';
import '../../../../../shared/widgets/severity_scale.dart';
import '../../../domain/entities/registration_draft.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Disability Information step (WHO ICF, doc §3.1). Gated behind a Yes/No so
/// the module is only collected — and serialized — when applicable.
class DisabilityStep extends StatelessWidget {
  const DisabilityStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    return FormSectionCard(
      title: 'Disability Information',
      children: [
        const FieldLabel('Does the citizen have a disability?'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SelectableOptionTile(
                label: 'Yes',
                isRadio: true,
                selected: draft.hasDisability,
                onTap: () => controller.setHasDisability(true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SelectableOptionTile(
                label: 'No',
                isRadio: true,
                selected: !draft.hasDisability,
                onTap: () => controller.setHasDisability(false),
              ),
            ),
          ],
        ),
        if (draft.hasDisability) ...[
        const SizedBox(height: 18),
        LabeledDropdown<DisabilityType>(
          label: 'Disability Type',
          hint: 'Select Primary Disability',
          items: DisabilityType.values,
          itemLabel: (t) => t.label,
          value: draft.disabilityType,
          onChanged: controller.setDisabilityType,
        ),
        const SizedBox(height: 18),
        const FieldLabel('Severity Level'),
        const SizedBox(height: 12),
        SeverityScale(
          value: draft.severityLevel,
          onChanged: controller.setSeverityLevel,
        ),
        const SizedBox(height: 18),
        const FieldLabel('Affected Area'),
        const SizedBox(height: 10),
        for (final area in AffectedArea.values) ...[
          SelectableOptionTile(
            label: area.label,
            selected: draft.affectedAreas.contains(area),
            onTap: () => controller.toggleAffectedArea(area),
          ),
          if (area == AffectedArea.other &&
              draft.affectedAreas.contains(AffectedArea.other)) ...[
            const SizedBox(height: 10),
            LabeledTextField(
              label: 'Please specify',
              hint: 'Describe the other affected area',
              initialValue: draft.affectedAreaOther,
              onChanged: controller.setAffectedAreaOther,
            ),
          ],
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        const FieldLabel('Goverment Disability Certificate Issued?'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SelectableOptionTile(
                label: 'Yes',
                isRadio: true,
                selected: draft.certificateIssued == true,
                onTap: () => controller.setCertificateIssued(true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SelectableOptionTile(
                label: 'No',
                isRadio: true,
                selected: draft.certificateIssued == false,
                onTap: () => controller.setCertificateIssued(false),
              ),
            ),
          ],
        ),
        ],
      ],
    );
  }
}
