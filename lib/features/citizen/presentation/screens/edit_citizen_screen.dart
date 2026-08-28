import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/error/failures.dart';
import '../../../../data/datasources/remote/remote_api.dart';
import '../../../../data/dto/api_dtos.dart';
import '../../../../shared/widgets/app_snack_bar.dart';
import '../../../../shared/widgets/form_section_card.dart';
import '../../../../shared/widgets/labeled_text_field.dart';
import '../../../../shared/widgets/wizard_nav_bar.dart';

/// Proposes changes to an existing citizen. Saving NEVER mutates the record —
/// it submits an edit_approval (PENDING_APPROVAL) that a Local Body Admin
/// reviews (§10.3 / architecture rule: edits are proposals).
class EditCitizenScreen extends StatefulWidget {
  const EditCitizenScreen({super.key, required this.citizen});

  /// Raw citizen row (snake_case keys) being edited.
  final Map<String, dynamic> citizen;

  @override
  State<EditCitizenScreen> createState() => _EditCitizenScreenState();
}

class _EditCitizenScreenState extends State<EditCitizenScreen> {
  /// Editable field → label. Identity numbers stay read-only; corrections to
  /// those go through a grievance (DATA_INACCURACY).
  static const Map<String, String> _editableFields = {
    'name_en': 'Full Name (English)',
    'name_np': 'Full Name (Nepali / देवनागरी)',
    'phone': 'Phone',
    'phone_alt': 'Alternate Phone',
    'email': 'Email',
    'tole': 'Tole',
    'religion': 'Religion',
    'ethnicity': 'Ethnicity',
    'mother_tongue': 'Mother Tongue',
  };

  late final Map<String, TextEditingController> _controllers = {
    for (final field in _editableFields.keys)
      field: TextEditingController(
          text: (widget.citizen[field] as String?) ?? ''),
  };
  final TextEditingController _reason = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _reason.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _changedValues => {
        for (final entry in _controllers.entries)
          if (entry.value.text.trim() !=
              (((widget.citizen[entry.key] as String?) ?? '').trim()))
            entry.key: entry.value.text.trim(),
      };

  Future<void> _submit() async {
    final changes = _changedValues;
    if (changes.isEmpty) {
      showAppSnackBar(context, 'No changes to submit.');
      return;
    }
    if (_reason.text.trim().isEmpty) {
      showAppSnackBar(context, 'A reason for the edit is required.',
          color: AppColors.danger);
      return;
    }
    setState(() => _submitting = true);
    try {
      await getIt<RemoteApi>().submitEdit(
        widget.citizen['id'] as String,
        EditRequest(newValues: changes, reason: _reason.text.trim()),
      );
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Edit submitted for approval — the record updates once a Local Body '
        'Admin approves it.',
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
        title: Text('Edit ${widget.citizen['name_en'] ?? 'Citizen'}'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                children: [
                  FormSectionCard(
                    title: 'Proposed Changes',
                    children: [
                      for (final entry in _editableFields.entries) ...[
                        LabeledTextField(
                          label: entry.value,
                          hint: '—',
                          controller: _controllers[entry.key],
                        ),
                        const SizedBox(height: 18),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  FormSectionCard(
                    title: 'Reason',
                    children: [
                      LabeledTextField(
                        label: 'Why is this edit needed?',
                        hint: 'e.g. Citizen reported a new phone number',
                        controller: _reason,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          WizardNavBar(
            onBack: () => Navigator.of(context).pop(),
            onNext: _submit,
            nextLabel: 'Submit for Approval',
            isBusy: _submitting,
          ),
        ],
      ),
    );
  }
}
