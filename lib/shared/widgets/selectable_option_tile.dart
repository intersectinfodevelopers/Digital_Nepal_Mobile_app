import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// A bordered, tappable row carrying a leading checkbox or radio control and a
/// label — used for the "Affected Area" multi-select and the Yes/No single
/// choice in the designs.
///
/// Set [isRadio] to render a circular radio control; otherwise a square
/// checkbox is drawn. Selection styling (navy fill + tinted border) is shared.
class SelectableOptionTile extends StatelessWidget {
  const SelectableOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.isRadio = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isRadio;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.navy.withValues(alpha: 0.06) : AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.navy : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            _Control(selected: selected, isRadio: isRadio),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: AppColors.textDark,
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Control extends StatelessWidget {
  const _Control({required this.selected, required this.isRadio});

  final bool selected;
  final bool isRadio;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius =
        BorderRadius.circular(isRadio ? 10 : 4);
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: selected && !isRadio ? AppColors.navy : AppColors.white,
        borderRadius: radius,
        border: Border.all(
          color: selected ? AppColors.navy : AppColors.border,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: isRadio
          ? (selected
              ? Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: AppColors.navy,
                    shape: BoxShape.circle,
                  ),
                )
              : null)
          : (selected
              ? const Icon(Icons.check, size: 14, color: AppColors.white)
              : null),
    );
  }
}
