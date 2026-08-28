import 'package:flutter/material.dart';

import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/labeled_dropdown.dart';
import '../../../../../shared/widgets/labeled_text_field.dart';
import '../../../domain/entities/registration_draft.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Step 4 — Employment, 10 categories with category-specific key sub-fields
/// (doc §3.2; MVP: category + key sub-fields).
class EmploymentStep extends StatelessWidget {
  const EmploymentStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  /// Key sub-fields per category (wire key → label/hint), from doc §3.2.
  static const Map<EmploymentCategory, List<({String key, String label, String hint})>>
      _subFieldSpecs = {
    EmploymentCategory.unemployed: [
      (key: 'duration', label: 'Unemployed since', hint: 'e.g. 8 months'),
      (key: 'skills', label: 'Skills', hint: 'e.g. carpentry, driving'),
    ],
    EmploymentCategory.selfEmployed: [
      (key: 'business_type', label: 'Business type', hint: 'e.g. retail shop'),
      (key: 'employees_count', label: 'Employees', hint: 'e.g. 2'),
    ],
    EmploymentCategory.farmer: [
      (key: 'land_area_ropani', label: 'Land area (Ropani)', hint: 'e.g. 12'),
      (key: 'primary_crop', label: 'Primary crop', hint: 'e.g. cardamom'),
    ],
    EmploymentCategory.governmentEmployee: [
      (key: 'office', label: 'Office', hint: 'e.g. District Education Office'),
      (key: 'grade', label: 'Grade', hint: 'Gazetted / Non-Gazetted'),
    ],
    EmploymentCategory.privateSector: [
      (key: 'company', label: 'Company', hint: 'Employer name'),
      (key: 'employment_type', label: 'Type', hint: 'Permanent / contract'),
    ],
    EmploymentCategory.foreignEmployment: [
      (key: 'country', label: 'Country', hint: 'e.g. Qatar'),
      (key: 'visa_type', label: 'Visa type', hint: 'e.g. Work permit'),
      (key: 'remittance_channel', label: 'Remittance channel', hint: 'Bank / mobile'),
    ],
    EmploymentCategory.student: [
      (key: 'institution', label: 'Institution', hint: 'School / college'),
      (key: 'field', label: 'Field of study', hint: 'e.g. management'),
    ],
    EmploymentCategory.homemaker: [
      (key: 'previously_employed', label: 'Previously employed?', hint: 'Yes / no, role'),
    ],
    EmploymentCategory.retired: [
      (key: 'pension_source', label: 'Pension source', hint: 'e.g. Nepal Army'),
    ],
    EmploymentCategory.disabledUnable: [
      (key: 'caregiver', label: 'Caregiver', hint: 'Name / relation'),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final employment = controller.draft.employment;
    final specs = _subFieldSpecs[employment.category] ?? const [];

    return FormSectionCard(
      title: 'Employment Status',
      children: [
        LabeledDropdown<EmploymentCategory>(
          label: 'Employment Category',
          hint: 'Select category',
          items: EmploymentCategory.values,
          itemLabel: (c) => c.label,
          value: employment.category,
          onChanged: controller.setEmploymentCategory,
        ),
        const SizedBox(height: 18),
        LabeledDropdown<IncomeBand>(
          label: 'Monthly Income Band',
          hint: 'Select income band',
          items: IncomeBand.values,
          itemLabel: (b) => b.label,
          value: employment.incomeBand,
          onChanged: controller.setEmploymentIncomeBand,
        ),
        for (final spec in specs) ...[
          const SizedBox(height: 18),
          LabeledTextField(
            // Key forces the internal controller to reset when the category
            // (and thus the field meaning) changes.
            key: ValueKey('${employment.category}.${spec.key}'),
            label: spec.label,
            hint: spec.hint,
            initialValue: employment.subFields[spec.key] ?? '',
            onChanged: (v) => controller.setEmploymentSubField(spec.key, v),
          ),
        ],
      ],
    );
  }
}
