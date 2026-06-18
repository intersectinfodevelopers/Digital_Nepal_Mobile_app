import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'form_section_card.dart';

/// Read-only GPS preview: a map placeholder with a centre pin, an accuracy
/// readout, locked latitude/longitude fields and a capture action — the "GPS &
/// Map Preview" design.
///
/// The map area is a styled placeholder so the screen works without a maps SDK;
/// swap the [mapBuilder] child later (e.g. google_maps_flutter) without touching
/// callers.
class GpsMapPreview extends StatelessWidget {
  const GpsMapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onCapture,
    required this.onEnterManually,
    this.accuracyMeters,
    this.isCapturing = false,
    this.mapBuilder,
  });

  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final bool isCapturing;
  final VoidCallback onCapture;
  final VoidCallback onEnterManually;
  final WidgetBuilder? mapBuilder;

  @override
  Widget build(BuildContext context) {
    final bool hasFix = latitude != null && longitude != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 170,
            width: double.infinity,
            child: mapBuilder?.call(context) ?? _MapPlaceholder(hasFix: hasFix),
          ),
        ),
        if (hasFix && accuracyMeters != null) ...[
          const SizedBox(height: 8),
          Text(
            '±${accuracyMeters!.round()}m — ${_accuracyLabel(accuracyMeters!)}',
            style: const TextStyle(
              color: AppColors.success,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 14),
        _CoordinateField(label: 'Latitude', value: _fmt(latitude)),
        const SizedBox(height: 12),
        _CoordinateField(label: 'Longitude', value: _fmt(longitude)),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: isCapturing ? null : onCapture,
            icon: isCapturing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.white),
                    ),
                  )
                : const Icon(Icons.my_location, size: 18),
            label: Text(isCapturing ? 'Capturing...' : 'Capture Location'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: AppColors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: onEnterManually,
            child: const Text(
              'Enter manually',
              style: TextStyle(
                color: AppColors.danger,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _fmt(double? v) => v == null ? '' : v.toStringAsFixed(6);

  static String _accuracyLabel(double meters) {
    if (meters <= 15) return 'Good';
    if (meters <= 40) return 'Fair';
    return 'Poor';
  }
}

class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder({required this.hasFix});

  final bool hasFix;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      child: Center(
        child: hasFix
            ? const Icon(Icons.location_on, color: AppColors.navy, size: 36)
            : const Text(
                'No location captured',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
      ),
    );
  }
}

class _CoordinateField extends StatelessWidget {
  const _CoordinateField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value.isEmpty ? '—' : value,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 14,
                  ),
                ),
              ),
              const Icon(Icons.lock_outline,
                  size: 16, color: AppColors.textMuted),
            ],
          ),
        ),
      ],
    );
  }
}
