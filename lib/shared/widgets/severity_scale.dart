import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Discrete 0..N severity selector (the "Severity Level" track in the design).
///
/// A draggable/ tappable track with one node per level. The selected node fills
/// navy; the active [descriptions] line is shown below.
class SeverityScale extends StatelessWidget {
  const SeverityScale({
    super.key,
    required this.value,
    required this.onChanged,
    this.maxLevel = 4,
    this.descriptions = const {
      0: 'No impact',
      1: 'Mild',
      2: 'Moderate',
      3: 'Severe',
      4: 'Profound',
    },
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int maxLevel;
  final Map<int, String> descriptions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // Track line.
                Container(
                  height: 4,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (int level = 0; level <= maxLevel; level++)
                      _LevelNode(
                        level: level,
                        selected: level == value,
                        onTap: () => onChanged(level),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Level-$value: ${descriptions[value] ?? ''}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.level,
    required this.selected,
    required this.onTap,
  });

  final int level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: selected ? 18 : 14,
            height: selected ? 18 : 14,
            decoration: BoxDecoration(
              color: selected ? AppColors.navy : AppColors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.navy : AppColors.border,
                width: 2,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$level',
            style: TextStyle(
              color: selected ? AppColors.navy : AppColors.textMuted,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
