import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Horizontal multi-step progress indicator for wizard flows.
///
/// Renders one numbered node per step joined by connector bars. Completed and
/// current steps use the navy brand colour; upcoming steps are muted. Optional
/// [labels] are shown beneath each node when supplied.
class StepIndicator extends StatelessWidget {
  const StepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    this.labels,
  }) : assert(labels == null || labels.length == totalSteps);

  /// Zero-based index of the active step.
  final int currentStep;
  final int totalSteps;
  final List<String>? labels;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        children: [
          Row(
            children: [
              for (int i = 0; i < totalSteps; i++) ...[
                _StepNode(
                  index: i,
                  isDone: i < currentStep,
                  isCurrent: i == currentStep,
                  // Compact nodes when many steps must fit one row.
                  size: totalSteps > 6 ? 22 : 28,
                ),
                if (i != totalSteps - 1)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: i < currentStep
                            ? AppColors.navy
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ],
          ),
          if (labels != null) ...[
            const SizedBox(height: 8),
            Text(
              'Step ${currentStep + 1} of $totalSteps  •  ${labels![currentStep]}',
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.index,
    required this.isDone,
    required this.isCurrent,
    this.size = 28,
  });

  final int index;
  final bool isDone;
  final bool isCurrent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bool active = isDone || isCurrent;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? AppColors.navy : AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: active ? AppColors.navy : AppColors.border,
          width: 1.5,
        ),
      ),
      child: isDone
          ? Icon(Icons.check, size: size * 0.55, color: AppColors.white)
          : Text(
              '${index + 1}',
              style: TextStyle(
                color: active ? AppColors.white : AppColors.textMuted,
                fontSize: size * 0.45,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}
