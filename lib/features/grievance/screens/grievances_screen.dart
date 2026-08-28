import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/enums.dart';
import '../../../core/di/injection.dart';
import '../../../core/error/failures.dart';
import '../../../data/datasources/remote/remote_api.dart';
import '../../../data/dto/api_dtos.dart';
import '../../../data/models/workflow_models.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../citizen/data/datasources/citizen_local_datasource.dart';

/// Grievance desk (§10.6): jurisdiction-scoped list, file on behalf of a
/// citizen, public-style tracking by GRV code, and reopen within 30 days of
/// closure. The escalation state machine renders as a read-only timeline.
class GrievancesScreen extends StatefulWidget {
  const GrievancesScreen({super.key});

  @override
  State<GrievancesScreen> createState() => _GrievancesScreenState();
}

class _GrievancesScreenState extends State<GrievancesScreen> {
  RemoteApi get _api => getIt<RemoteApi>();

  List<GrievanceModel> _grievances = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final page = await _api.listGrievances(const GrievanceQuery());
      if (!mounted) return;
      setState(() {
        _grievances = page.items;
        _loading = false;
      });
    } on AppFailure catch (f) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnackBar(context, f.message, color: AppColors.danger);
    }
  }

  Future<void> _file() async {
    final filed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const _FileGrievanceScreen()),
    );
    if (filed == true) _load();
  }

  Future<void> _track() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Track grievance'),
        content: TextField(
          controller: controller,
          decoration:
              const InputDecoration(hintText: 'e.g. GRV-2026-000101'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Track'),
          ),
        ],
      ),
    );
    if (code == null || code.isEmpty || !mounted) return;
    try {
      final grievance = await _api.trackGrievance(code);
      if (!mounted) return;
      showAppSnackBar(
        context,
        '${grievance.trackingCode}: ${grievance.status.label}',
        color: AppColors.success,
      );
    } on AppFailure catch (f) {
      if (mounted) showAppSnackBar(context, f.message, color: AppColors.danger);
    }
  }

  Future<void> _reopen(GrievanceModel grievance) async {
    try {
      await _api.reopenGrievance(grievance.id);
      if (mounted) {
        showAppSnackBar(context, 'Grievance reopened.',
            color: AppColors.success);
      }
      await _load();
    } on AppFailure catch (f) {
      if (mounted) showAppSnackBar(context, f.message, color: AppColors.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Grievances'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.travel_explore_outlined),
            tooltip: 'Track by code',
            onPressed: _track,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.white,
        onPressed: _file,
        icon: const Icon(Icons.add),
        label: const Text('File'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _grievances.isEmpty
              ? const Center(
                  child: Text(
                    'No grievances filed yet.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _grievances.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _GrievanceTile(
                      grievance: _grievances[index],
                      onReopen: _reopen,
                    ),
                  ),
                ),
    );
  }
}

class _GrievanceTile extends StatelessWidget {
  const _GrievanceTile({required this.grievance, required this.onReopen});

  final GrievanceModel grievance;
  final ValueChanged<GrievanceModel> onReopen;

  /// Escalation path travelled so far (read-only status timeline). For the
  /// MVP we show received → in-progress → current.
  List<GrievanceStatus> get _timeline {
    const base = [GrievanceStatus.received, GrievanceStatus.inProgress];
    if (base.contains(grievance.status)) {
      return base.sublist(0, base.indexOf(grievance.status) + 1);
    }
    return [...base, grievance.status];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          title: Text(
            '${grievance.trackingCode ?? grievance.id} · '
            '${grievance.category.label}',
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(
                status: switch (grievance.status) {
                  GrievanceStatus.resolvedWard ||
                  GrievanceStatus.resolvedJudicial ||
                  GrievanceStatus.resolvedBoard =>
                    WorkStatus.approved,
                  GrievanceStatus.closed ||
                  GrievanceStatus.closedInvalid =>
                    WorkStatus.rejected,
                  _ => WorkStatus.pending,
                },
                labelOverride: grievance.status.label,
              ),
            ),
          ),
          children: [
            if (grievance.citizenName != null)
              _line('Citizen', grievance.citizenName!),
            if ((grievance.description ?? '').isNotEmpty)
              _line('Description', grievance.description!),
            const SizedBox(height: 6),
            for (final (index, status) in _timeline.indexed)
              Row(
                children: [
                  Icon(
                    Icons.radio_button_checked,
                    size: 14,
                    color: status == grievance.status
                        ? AppColors.navy
                        : AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    status.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textDark,
                      fontWeight: index == _timeline.length - 1
                          ? FontWeight.w800
                          : null,
                    ),
                  ),
                ],
              ),
            if (grievance.canReopen)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => onReopen(grievance),
                  child: const Text('Reopen'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 90,
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      color: AppColors.textDark, fontSize: 12.5)),
            ),
          ],
        ),
      );
}

/// File a grievance on behalf of a registered citizen.
class _FileGrievanceScreen extends StatefulWidget {
  const _FileGrievanceScreen();

  @override
  State<_FileGrievanceScreen> createState() => _FileGrievanceScreenState();
}

class _FileGrievanceScreenState extends State<_FileGrievanceScreen> {
  final CitizenLocalDatasource _local = CitizenLocalDatasource();
  final TextEditingController _description = TextEditingController();

  List<LocalCitizenRecord> _citizens = const [];
  LocalCitizenRecord? _citizen;
  GrievanceCategory _category = GrievanceCategory.dataInaccuracy;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _local.searchRecords().then((records) {
      if (mounted) setState(() => _citizens = records);
    });
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_citizen == null) {
      showAppSnackBar(context, 'Select the citizen filing the grievance.',
          color: AppColors.danger);
      return;
    }
    if (_description.text.trim().isEmpty) {
      showAppSnackBar(context, 'Describe the grievance.',
          color: AppColors.danger);
      return;
    }
    setState(() => _submitting = true);
    try {
      final grievance = await getIt<RemoteApi>().fileGrievance(GrievanceRequest(
        citizenId: _citizen!.citizenId,
        category: _category,
        description: _description.text.trim(),
      ));
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Filed — tracking code ${grievance.trackingCode}.',
        color: AppColors.success,
      );
      Navigator.of(context).pop(true);
    } on AppFailure catch (f) {
      if (mounted) showAppSnackBar(context, f.message, color: AppColors.danger);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('File Grievance'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<LocalCitizenRecord>(
            initialValue: _citizen,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Citizen'),
            items: [
              for (final citizen in _citizens)
                DropdownMenuItem(value: citizen, child: Text(citizen.nameEn)),
            ],
            onChanged: (v) => setState(() => _citizen = v),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<GrievanceCategory>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              for (final category in GrievanceCategory.values)
                DropdownMenuItem(
                  value: category,
                  child: Text('${category.label} · ${category.labelNp}'),
                ),
            ],
            onChanged: (v) => setState(
                () => _category = v ?? GrievanceCategory.dataInaccuracy),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _description,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Description',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navy,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Filing…' : 'File Grievance'),
          ),
        ],
      ),
    );
  }
}
