import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../shared/widgets/labeled_text_field.dart';
import '../../../../../shared/widgets/primary_button.dart';

/// Bottom sheet for typing coordinates by hand when GPS is unavailable —
/// the "Enter manually" fallback on the GPS step. Pops a
/// `({double lat, double lng})` record on save, or null on cancel.
class ManualCoordinatesSheet extends StatefulWidget {
  const ManualCoordinatesSheet({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
  });

  final double? initialLatitude;
  final double? initialLongitude;

  @override
  State<ManualCoordinatesSheet> createState() => _ManualCoordinatesSheetState();
}

class _ManualCoordinatesSheetState extends State<ManualCoordinatesSheet> {
  late final TextEditingController _lat = TextEditingController(
    text: widget.initialLatitude?.toStringAsFixed(6) ?? '',
  );
  late final TextEditingController _lng = TextEditingController(
    text: widget.initialLongitude?.toStringAsFixed(6) ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  void _save() {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (lat == null || lng == null) {
      setState(() => _error = 'Enter valid numbers for both fields.');
      return;
    }
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      setState(() => _error = 'Latitude must be -90..90 and longitude -180..180.');
      return;
    }
    Navigator.of(context).pop((lat: lat, lng: lng));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Enter coordinates manually',
              style: TextStyle(
                color: AppColors.navy,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'Latitude',
              hint: 'e.g. 27.717245',
              controller: _lat,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true, signed: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
              ],
            ),
            const SizedBox(height: 14),
            LabeledTextField(
              label: 'Longitude',
              hint: 'e.g. 85.323961',
              controller: _lng,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true, signed: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(label: 'Save Location', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
