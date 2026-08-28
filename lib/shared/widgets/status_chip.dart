import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Workflow status used by chips across the app.
enum WorkStatus { pending, approved, rejected }

extension WorkStatusX on WorkStatus {
  String get label => switch (this) {
        WorkStatus.pending => 'Pending',
        WorkStatus.approved => 'Approved',
        WorkStatus.rejected => 'Rejected',
      };

  Color get color => switch (this) {
        WorkStatus.pending => AppColors.warning,
        WorkStatus.approved => AppColors.success,
        WorkStatus.rejected => AppColors.danger,
      };
}

/// A small rounded pill showing a coloured status label.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    this.showDot = false,
    this.labelOverride,
  });

  final WorkStatus status;
  final bool showDot;

  /// Custom text keeping the status colour (e.g. "Synced" on approved-green).
  final String? labelOverride;

  @override
  Widget build(BuildContext context) {
    final Color color = status.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            labelOverride ?? status.label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
