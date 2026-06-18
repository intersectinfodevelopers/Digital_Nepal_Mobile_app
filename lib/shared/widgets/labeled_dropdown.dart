import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'form_section_card.dart';

/// Generic labelled dropdown matching [LabeledTextField]'s look.
///
/// Works for any value type [T]; provide [items] with their display labels via
/// [itemLabel]. Shows [hint] when nothing is selected.
class LabeledDropdown<T> extends StatelessWidget {
  const LabeledDropdown({
    super.key,
    required this.label,
    required this.hint,
    required this.items,
    required this.itemLabel,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String hint;
  final List<T> items;
  final String Function(T) itemLabel;
  final T? value;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    const OutlineInputBorder base = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
      borderSide: BorderSide(color: AppColors.border),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        const SizedBox(height: 8),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textMuted),
          hint: Text(
            hint,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          decoration: const InputDecoration(
            isDense: true,
            contentPadding:
                EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: base,
            enabledBorder: base,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              borderSide: BorderSide(color: AppColors.navy, width: 1.5),
            ),
          ),
          items: [
            for (final item in items)
              DropdownMenuItem<T>(
                value: item,
                child: Text(
                  itemLabel(item),
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 14,
                  ),
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}
