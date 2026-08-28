import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/labeled_dropdown.dart';
import '../../../../../shared/widgets/labeled_text_field.dart';
import '../../../../../shared/widgets/selectable_option_tile.dart';
import '../../../domain/entities/registration_draft.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Step 2 — Core Identity (doc §7.2 step 3: name NP+EN, DOB, sex,
/// NID/citizenship number, contact, digital literacy).
class IdentityStep extends StatelessWidget {
  const IdentityStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  @override
  Widget build(BuildContext context) {
    final identity = controller.draft.identity;
    return Column(
      children: [
        FormSectionCard(
          title: 'Core Identity',
          children: [
            LabeledTextField(
              label: 'Full Name (English)',
              hint: 'e.g. Hari Thapa',
              initialValue: identity.nameEn,
              textInputAction: TextInputAction.next,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(nameEn: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Full Name (Nepali / देवनागरी)',
              hint: 'e.g. हरि थापा',
              initialValue: identity.nameNp,
              textInputAction: TextInputAction.next,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(nameNp: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Citizenship Number',
              hint: 'e.g. 12-01-75-04567',
              initialValue: identity.citizenshipNo,
              textInputAction: TextInputAction.next,
              onChanged: (v) => controller
                  .updateIdentity((i) => i.copyWith(citizenshipNo: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'National ID (NID) — optional',
              hint: 'Verified automatically when online',
              initialValue: identity.nid,
              keyboardType: TextInputType.number,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(nid: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Passport Number — optional',
              hint: 'If available',
              initialValue: identity.passportNo,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(passportNo: v)),
            ),
            const SizedBox(height: 18),
            _DobField(
              value: identity.dob,
              onChanged: (dob) =>
                  controller.updateIdentity((i) => i.copyWith(dob: dob)),
            ),
            const SizedBox(height: 18),
            LabeledDropdown<String>(
              label: 'Blood Group — optional',
              hint: 'Select blood group',
              items: CoreIdentity.bloodGroups,
              itemLabel: (b) => b,
              value: identity.bloodGroup.isEmpty ? null : identity.bloodGroup,
              onChanged: (v) => controller
                  .updateIdentity((i) => i.copyWith(bloodGroup: v ?? '')),
            ),
            const SizedBox(height: 18),
            const FieldLabel('Sex'),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final sex in Sex.values) ...[
                  Expanded(
                    child: SelectableOptionTile(
                      label: sex.label,
                      isRadio: true,
                      selected: identity.sex == sex,
                      onTap: () => controller
                          .updateIdentity((i) => i.copyWith(sex: sex)),
                    ),
                  ),
                  if (sex != Sex.values.last) const SizedBox(width: 10),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        FormSectionCard(
          title: 'Contact & Digital Access',
          children: [
            LabeledTextField(
              label: 'Phone — optional',
              hint: '98XXXXXXXX',
              initialValue: identity.phone,
              keyboardType: TextInputType.phone,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(phone: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Alternate Phone — optional',
              hint: '98XXXXXXXX',
              initialValue: identity.phoneAlt,
              keyboardType: TextInputType.phone,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(phoneAlt: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Email — optional',
              hint: 'name@example.com',
              initialValue: identity.email,
              keyboardType: TextInputType.emailAddress,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(email: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Tole (sub-ward location) — optional',
              hint: 'e.g. Siddhithumka',
              initialValue: identity.tole,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(tole: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Religion — optional',
              hint: 'e.g. Hindu',
              initialValue: identity.religion,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(religion: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Ethnicity — optional',
              hint: 'e.g. Rai',
              initialValue: identity.ethnicity,
              onChanged: (v) =>
                  controller.updateIdentity((i) => i.copyWith(ethnicity: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Mother Tongue — optional',
              hint: 'e.g. Bantawa',
              initialValue: identity.motherTongue,
              onChanged: (v) => controller
                  .updateIdentity((i) => i.copyWith(motherTongue: v)),
            ),
            const SizedBox(height: 18),
            LabeledDropdown<DigitalLiteracy>(
              label: 'Digital Literacy',
              hint: 'Select level',
              items: DigitalLiteracy.values,
              itemLabel: (d) => d.label,
              value: identity.digitalLiteracy,
              onChanged: (v) => controller
                  .updateIdentity((i) => i.copyWith(digitalLiteracy: v)),
            ),
            const SizedBox(height: 14),
            SelectableOptionTile(
              label: 'Citizen owns a smartphone',
              selected: identity.hasSmartphone,
              onTap: () => controller.updateIdentity(
                  (i) => i.copyWith(hasSmartphone: !i.hasSmartphone)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Read-only field that opens the platform date picker for date of birth.
class _DobField extends StatelessWidget {
  const _DobField({required this.value, required this.onChanged});

  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final String display = value == null
        ? 'Select date of birth'
        : '${value!.year}-${value!.month.toString().padLeft(2, '0')}-'
            '${value!.day.toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Date of Birth (AD)'),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: value ?? DateTime(now.year - 25),
              firstDate: DateTime(1900),
              lastDate: now,
            );
            if (picked != null) onChanged(picked);
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    display,
                    style: TextStyle(
                      color: value == null
                          ? AppColors.textMuted
                          : AppColors.textDark,
                      fontSize: 14,
                    ),
                  ),
                ),
                const Icon(Icons.calendar_today_outlined,
                    size: 18, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
