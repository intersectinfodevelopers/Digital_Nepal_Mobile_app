import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/enums.dart';
import '../../../core/di/injection.dart';
import '../../../core/error/failures.dart';
import '../../../core/session/session_manager.dart';
import '../../../data/datasources/remote/remote_api.dart';
import '../../../data/models/workflow_models.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/status_chip.dart';

/// ID card worklist (§10.5), jurisdiction-scoped.
///
/// Ward Admins mark APPROVED cards collected; Local Body Admins approve /
/// reject / revoke. Cards are initiated from a citizen's detail screen where
/// eligibility is visible. Each card expands into a read-only state-machine
/// timeline; PDF/QR are generated server-side — the app only shows the URL.
class IdCardsScreen extends StatefulWidget {
  const IdCardsScreen({super.key});

  @override
  State<IdCardsScreen> createState() => _IdCardsScreenState();
}

class _IdCardsScreenState extends State<IdCardsScreen> {
  RemoteApi get _api => getIt<RemoteApi>();
  UserRole? get _role => getIt<SessionManager>().currentUser?.role;

  List<IdCardModel> _cards = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final cards = await _api.listIdCards();
      if (!mounted) return;
      setState(() {
        _cards = cards;
        _loading = false;
      });
    } on AppFailure catch (f) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnackBar(context, f.message, color: AppColors.danger);
    }
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      if (mounted) showAppSnackBar(context, success, color: AppColors.success);
      await _load();
    } on AppFailure catch (f) {
      if (mounted) showAppSnackBar(context, f.message, color: AppColors.danger);
    }
  }

  Future<void> _withReason(
      String title, Future<void> Function(String) action) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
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
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (reason == null || reason.isEmpty) return;
    await _run(() => action(reason), '$title — done.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('ID Cards'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _cards.isEmpty
              ? const Center(
                  child: Text(
                    'No ID cards in your jurisdiction yet.\n'
                    'Initiate one from a citizen\'s record.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _cards.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _CardTile(
                      card: _cards[index],
                      role: _role,
                      onApprove: (c) =>
                          _run(() => _api.approveIdCard(c.id), 'Card approved.'),
                      onCollect: (c) => _run(() => _api.collectIdCard(c.id),
                          'Card marked collected.'),
                      onReject: (c) => _withReason(
                          'Reject card', (r) => _api.rejectIdCard(c.id, r)),
                      onRevoke: (c) => _withReason(
                          'Revoke card', (r) => _api.revokeIdCard(c.id, r)),
                    ),
                  ),
                ),
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({
    required this.card,
    required this.role,
    required this.onApprove,
    required this.onCollect,
    required this.onReject,
    required this.onRevoke,
  });

  final IdCardModel card;
  final UserRole? role;
  final ValueChanged<IdCardModel> onApprove;
  final ValueChanged<IdCardModel> onCollect;
  final ValueChanged<IdCardModel> onReject;
  final ValueChanged<IdCardModel> onRevoke;

  /// The 12-state machine rendered as a read-only timeline. Rejection /
  /// revocation / expiry replace the tail when they occurred.
  List<IdCardStatus> get _timeline {
    const happyPath = [
      IdCardStatus.initiated,
      IdCardStatus.pendingApproval,
      IdCardStatus.caoReview,
      IdCardStatus.pdfGeneration,
      IdCardStatus.qrSigned,
      IdCardStatus.smsPending,
      IdCardStatus.approved,
      IdCardStatus.collected,
    ];
    if (happyPath.contains(card.status)) return happyPath;
    return [...happyPath.takeWhile((s) => s != IdCardStatus.approved),
        card.status];
  }

  @override
  Widget build(BuildContext context) {
    final isLocalBody = role == UserRole.localBodyAdmin;
    final isWardAdmin = role == UserRole.wardAdmin;
    final reached = _timeline.indexOf(card.status);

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
            '${card.cardType.label}'
            '${card.citizenName != null ? ' — ${card.citizenName}' : ''}',
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(
                status: switch (card.status) {
                  IdCardStatus.approved ||
                  IdCardStatus.collected =>
                    WorkStatus.approved,
                  IdCardStatus.rejected ||
                  IdCardStatus.revoked ||
                  IdCardStatus.expired ||
                  IdCardStatus.pdfError =>
                    WorkStatus.rejected,
                  _ => WorkStatus.pending,
                },
                labelOverride: card.status.label,
              ),
            ),
          ),
          children: [
            // Read-only state timeline.
            for (final (index, status) in _timeline.indexed)
              Row(
                children: [
                  Icon(
                    index <= reached
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 14,
                    color: index <= reached
                        ? AppColors.navy
                        : AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    status.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: index <= reached
                          ? AppColors.textDark
                          : AppColors.textMuted,
                      fontWeight:
                          status == card.status ? FontWeight.w800 : null,
                    ),
                  ),
                ],
              ),
            if (card.pdfUrl != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.picture_as_pdf_outlined,
                      size: 16, color: AppColors.crimson),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      card.pdfUrl!,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11.5),
                    ),
                  ),
                  // QR is server-signed; the app shows a placeholder only.
                  const Icon(Icons.qr_code_2,
                      size: 28, color: AppColors.textMuted),
                ],
              ),
            ],
            if (card.reason != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Reason: ${card.reason}',
                  style:
                      const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                if (isLocalBody &&
                    const [
                      IdCardStatus.initiated,
                      IdCardStatus.pendingApproval,
                      IdCardStatus.caoReview,
                    ].contains(card.status)) ...[
                  TextButton(
                      onPressed: () => onReject(card),
                      style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger),
                      child: const Text('Reject')),
                  TextButton(
                      onPressed: () => onApprove(card),
                      child: const Text('Approve')),
                ],
                if (isWardAdmin && card.status.isCollectable)
                  TextButton(
                      onPressed: () => onCollect(card),
                      child: const Text('Mark collected')),
                if (isLocalBody &&
                    const [IdCardStatus.approved, IdCardStatus.collected]
                        .contains(card.status))
                  TextButton(
                      onPressed: () => onRevoke(card),
                      style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger),
                      child: const Text('Revoke')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
