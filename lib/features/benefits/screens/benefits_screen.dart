import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/di/injection.dart';
import '../../../core/error/failures.dart';
import '../../../data/datasources/remote/remote_api.dart';
import '../../../data/models/workflow_models.dart';
import '../../../shared/widgets/app_snack_bar.dart';

/// Benefit disbursement register (Local Body, §10.8). New disbursements are
/// recorded from an eligible citizen's detail screen; this is the ledger.
class BenefitsScreen extends StatefulWidget {
  const BenefitsScreen({super.key});

  @override
  State<BenefitsScreen> createState() => _BenefitsScreenState();
}

class _BenefitsScreenState extends State<BenefitsScreen> {
  List<BenefitDisbursementModel> _disbursements = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await getIt<RemoteApi>().listDisbursements();
      if (!mounted) return;
      setState(() {
        _disbursements = rows;
        _loading = false;
      });
    } on AppFailure catch (f) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnackBar(context, f.message, color: AppColors.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Benefit Disbursements'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _disbursements.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No disbursements recorded yet.\n\nOpen an eligible '
                      'citizen\'s record and use the payments action in the '
                      'Eligibility section to record one.',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 14),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _disbursements.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final row = _disbursements[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.payments_outlined,
                                color: AppColors.navy),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row.benefitType.label,
                                    style: const TextStyle(
                                      color: AppColors.textDark,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${row.method.label}'
                                    '${row.period != null ? ' · ${row.period}' : ''}'
                                    '${row.disbursedAt != null ? ' · ${row.disbursedAt!.toIso8601String().substring(0, 10)}' : ''}',
                                    style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Rs. ${row.amountNpr.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: AppColors.navy,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
