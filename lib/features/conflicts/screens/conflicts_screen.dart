import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/enums.dart';
import '../../../core/di/injection.dart';
import '../../../data/datasources/remote/remote_api.dart';
import '../../../data/models/workflow_models.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/form_section_card.dart';
import '../bloc/conflicts_cubit.dart';

/// Sync-conflict resolution (Local Body Admin, §10.9): server vs device
/// side-by-side for each conflicting field, resolved as keep-server,
/// use-device, or a field-level merge.
class ConflictsScreen extends StatelessWidget {
  const ConflictsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ConflictsCubit(getIt<RemoteApi>())..load(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Sync Conflicts'),
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.navy,
          elevation: 0,
        ),
        body: BlocConsumer<ConflictsCubit, ConflictsState>(
          listenWhen: (_, next) =>
              next is ConflictsLoaded && next.notice != null,
          listener: (context, state) =>
              showAppSnackBar(context, (state as ConflictsLoaded).notice!),
          builder: (context, state) => switch (state) {
            ConflictsLoading() =>
              const Center(child: CircularProgressIndicator()),
            ConflictsError(:final message) => Center(
                child: Text(message,
                    style: const TextStyle(color: AppColors.textMuted)),
              ),
            ConflictsLoaded(:final conflicts) => conflicts.isEmpty
                ? const Center(
                    child: Text(
                      'No conflicts pending review.',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 14),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => context.read<ConflictsCubit>().load(),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: conflicts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) =>
                          _ConflictCard(conflict: conflicts[index]),
                    ),
                  ),
          },
        ),
      ),
    );
  }
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({required this.conflict});

  final SyncConflictModel conflict;

  /// Fields to compare: the registered conflicting set, or every key that
  /// differs when the registry didn't enumerate them.
  List<String> get _fields => conflict.conflictingFields.isNotEmpty
      ? conflict.conflictingFields
      : conflict.deviceVersion.keys
          .where((k) =>
              conflict.serverVersion[k] != conflict.deviceVersion[k] &&
              k != 'version_number' &&
              k != 'updated_at')
          .toList();

  @override
  Widget build(BuildContext context) {
    return FormSectionCard(
      title: conflict.citizenName ??
          (conflict.deviceVersion['name_en'] as String?) ??
          conflict.id,
      children: [
        Text(
          'Server v${conflict.serverVersion['version_number'] ?? '?'} vs '
          'device v${conflict.deviceVersion['version_number'] ?? '?'}',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        // Header row.
        const Row(
          children: [
            SizedBox(width: 96),
            Expanded(
              child: Text('SERVER',
                  style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 11,
                      fontWeight: FontWeight.w800)),
            ),
            Expanded(
              child: Text('THIS DEVICE',
                  style: TextStyle(
                      color: AppColors.crimson,
                      fontSize: 11,
                      fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final field in _fields)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    _pretty(field),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${conflict.serverVersion[field] ?? '—'}',
                    style: const TextStyle(
                        color: AppColors.textDark, fontSize: 12.5),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${conflict.deviceVersion[field] ?? '—'}',
                    style: const TextStyle(
                        color: AppColors.textDark, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => context.read<ConflictsCubit>().resolve(
                  conflict.id, ConflictResolution.resolvedServer),
              child: const Text('Keep server'),
            ),
            OutlinedButton(
              onPressed: () => context.read<ConflictsCubit>().resolve(
                  conflict.id, ConflictResolution.resolvedDevice),
              child: const Text('Use device'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: () => _merge(context),
              child: const Text('Merge…'),
            ),
          ],
        ),
      ],
    );
  }

  /// Field-level merge: pick server or device per conflicting field.
  Future<void> _merge(BuildContext context) async {
    final cubit = context.read<ConflictsCubit>();
    final picks = <String, bool>{for (final f in _fields) f: true};

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Merge fields'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in _fields)
                  SwitchListTile(
                    dense: true,
                    title: Text(_pretty(field),
                        style: const TextStyle(fontSize: 13.5)),
                    subtitle: Text(
                      picks[field]!
                          ? 'Server: ${conflict.serverVersion[field] ?? '—'}'
                          : 'Device: ${conflict.deviceVersion[field] ?? '—'}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: picks[field]!,
                    onChanged: (v) => setState(() => picks[field] = v),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Apply merge'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    await cubit.resolve(
      conflict.id,
      ConflictResolution.resolvedMerge,
      mergedValues: {
        for (final field in _fields)
          field: picks[field]!
              ? conflict.serverVersion[field]
              : conflict.deviceVersion[field],
      },
    );
  }

  static String _pretty(String key) => key
      .split('_')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}
