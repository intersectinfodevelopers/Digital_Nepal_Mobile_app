import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/di/injection.dart';
import '../../../core/session/session_manager.dart';
import '../../../data/datasources/remote/remote_api.dart';
import '../../../data/models/workflow_models.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/form_section_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../bloc/approvals_cubit.dart';

/// Edit approval queue (Local Body Admin, §10.4): every proposed citizen edit
/// with an old→new diff. Approve applies it; Reject requires a reason. The
/// submitter can never approve their own edit.
class ApprovalsScreen extends StatelessWidget {
  const ApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ApprovalsCubit(getIt<RemoteApi>())..load(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Edit Approvals'),
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.navy,
          elevation: 0,
        ),
        body: BlocConsumer<ApprovalsCubit, ApprovalsState>(
          listenWhen: (_, next) =>
              next is ApprovalsLoaded && next.notice != null,
          listener: (context, state) => showAppSnackBar(
              context, (state as ApprovalsLoaded).notice!),
          builder: (context, state) => switch (state) {
            ApprovalsLoading() =>
              const Center(child: CircularProgressIndicator()),
            ApprovalsError(:final message) => Center(
                child: Text(message,
                    style: const TextStyle(color: AppColors.textMuted)),
              ),
            ApprovalsLoaded(:final approvals) => approvals.isEmpty
                ? const Center(
                    child: Text(
                      'No pending edit approvals.',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 14),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => context.read<ApprovalsCubit>().load(),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: approvals.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) =>
                          _ApprovalCard(approval: approvals[index]),
                    ),
                  ),
          },
        ),
      ),
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({required this.approval});

  final EditApprovalModel approval;

  @override
  Widget build(BuildContext context) {
    final currentUser = getIt<SessionManager>().currentUser;
    final isOwn = approval.submittedBy == currentUser?.id;

    return FormSectionCard(
      title: approval.citizenName ?? approval.citizenId,
      children: [
        Row(
          children: [
            StatusChip(
              status: WorkStatus.pending,
              labelOverride: approval.status.label,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'by ${approval.submittedBy}'
                '${isOwn ? ' (you)' : ''}',
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ),
          ],
        ),
        if ((approval.reason ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Reason: ${approval.reason}',
            style: const TextStyle(color: AppColors.textDark, fontSize: 12.5),
          ),
        ],
        const SizedBox(height: 12),
        // Old → new diff, field by field.
        for (final entry in approval.newValues.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    _pretty(entry.key),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text:
                              '${approval.oldValues[entry.key] ?? '—'}',
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 12.5,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const TextSpan(text: '   →   '),
                        TextSpan(
                          text: '${entry.value}',
                          style: const TextStyle(
                            color: AppColors.success,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => _reject(context),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('Reject'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              // No self-approval (§14) — also enforced by the API.
              onPressed: isOwn
                  ? null
                  : () =>
                      context.read<ApprovalsCubit>().approve(approval.id),
              child: Text(isOwn ? 'Cannot self-approve' : 'Approve'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _reject(BuildContext context) async {
    final cubit = context.read<ApprovalsCubit>();
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject edit'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Reason (required)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (reason == null || reason.isEmpty) return;
    await cubit.reject(approval.id, reason);
  }

  static String _pretty(String key) => key
      .split('_')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}
