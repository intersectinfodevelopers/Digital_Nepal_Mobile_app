import 'package:flutter/material.dart';

import '../../../../../core/constants/enums.dart' show ConstructionType;
import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/labeled_dropdown.dart';
import '../../../../../shared/widgets/labeled_text_field.dart';
import '../../../../../shared/widgets/selectable_option_tile.dart';
import '../../../domain/entities/registration_draft.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Step 7 — Household & Social, core MVP fields (doc §13.1 / household table).
class HouseholdStep extends StatelessWidget {
  const HouseholdStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  @override
  Widget build(BuildContext context) {
    final household = controller.draft.household;
    return Column(
      children: [
        FormSectionCard(
          title: 'Housing',
          children: [
            LabeledDropdown<HouseType>(
              label: 'House Ownership',
              hint: 'Select type',
              items: HouseType.values,
              itemLabel: (t) => t.label,
              value: household.houseType,
              onChanged: (v) =>
                  controller.updateHousehold((h) => h.copyWith(houseType: v)),
            ),
            const SizedBox(height: 18),
            LabeledDropdown<ConstructionType>(
              label: 'Construction Type',
              hint: 'Select type',
              items: ConstructionType.values,
              itemLabel: (t) => t.label,
              value: household.constructionType,
              onChanged: (v) => controller
                  .updateHousehold((h) => h.copyWith(constructionType: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Number of Rooms',
              hint: 'e.g. 4',
              keyboardType: TextInputType.number,
              initialValue: household.roomCount?.toString() ?? '',
              onChanged: (v) => controller.updateHousehold(
                  (h) => h.copyWith(roomCount: int.tryParse(v))),
            ),
            const SizedBox(height: 14),
            SelectableOptionTile(
              label: 'Family owns land',
              selected: household.landOwned,
              onTap: () => controller.updateHousehold(
                  (h) => h.copyWith(landOwned: !h.landOwned)),
            ),
            if (household.landOwned) ...[
              const SizedBox(height: 14),
              LabeledTextField(
                label: 'Land Area (Ropani)',
                hint: 'e.g. 8.5',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                initialValue: household.landAreaRopani,
                onChanged: (v) => controller
                    .updateHousehold((h) => h.copyWith(landAreaRopani: v)),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        FormSectionCard(
          title: 'Utilities',
          children: [
            LabeledDropdown<ElectricitySource>(
              label: 'Electricity',
              hint: 'Select source',
              items: ElectricitySource.values,
              itemLabel: (e) => e.label,
              value: household.electricity,
              onChanged: (v) =>
                  controller.updateHousehold((h) => h.copyWith(electricity: v)),
            ),
            const SizedBox(height: 18),
            LabeledDropdown<WaterSource>(
              label: 'Water Source',
              hint: 'Select source',
              items: WaterSource.values,
              itemLabel: (w) => w.label,
              value: household.waterSource,
              onChanged: (v) =>
                  controller.updateHousehold((h) => h.copyWith(waterSource: v)),
            ),
            const SizedBox(height: 18),
            LabeledDropdown<Sanitation>(
              label: 'Sanitation',
              hint: 'Select type',
              items: Sanitation.values,
              itemLabel: (s) => s.label,
              value: household.sanitation,
              onChanged: (v) =>
                  controller.updateHousehold((h) => h.copyWith(sanitation: v)),
            ),
            const SizedBox(height: 18),
            LabeledDropdown<InternetAccess>(
              label: 'Internet Access',
              hint: 'Select type',
              items: InternetAccess.values,
              itemLabel: (i) => i.label,
              value: household.internetAccess,
              onChanged: (v) => controller
                  .updateHousehold((h) => h.copyWith(internetAccess: v)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FormSectionCard(
          title: 'Economic',
          children: [
            SelectableOptionTile(
              label: 'Household has a bank account',
              selected: household.hasBankAccount,
              onTap: () => controller.updateHousehold(
                  (h) => h.copyWith(hasBankAccount: !h.hasBankAccount)),
            ),
            if (household.hasBankAccount) ...[
              const SizedBox(height: 14),
              LabeledTextField(
                label: 'Bank Name',
                hint: 'e.g. Rastriya Banijya Bank',
                initialValue: household.bankName,
                onChanged: (v) =>
                    controller.updateHousehold((h) => h.copyWith(bankName: v)),
              ),
            ],
            const SizedBox(height: 18),
            LabeledDropdown<IncomeBand>(
              label: 'Household Monthly Income',
              hint: 'Select income band',
              items: IncomeBand.values,
              itemLabel: (b) => b.label,
              value: household.monthlyIncomeBand,
              onChanged: (v) => controller
                  .updateHousehold((h) => h.copyWith(monthlyIncomeBand: v)),
            ),
            const SizedBox(height: 18),
            LabeledTextField(
              label: 'Dependents',
              hint: 'Number of dependents, e.g. 3',
              keyboardType: TextInputType.number,
              initialValue: household.dependentCount?.toString() ?? '',
              onChanged: (v) => controller.updateHousehold(
                  (h) => h.copyWith(dependentCount: int.tryParse(v))),
            ),
          ],
        ),
      ],
    );
  }
}
