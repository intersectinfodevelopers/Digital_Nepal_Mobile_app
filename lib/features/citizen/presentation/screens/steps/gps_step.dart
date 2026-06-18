import 'package:flutter/material.dart';

import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/gps_map_preview.dart';
import '../../controllers/citizen_registration_controller.dart';
import 'manual_coordinates_sheet.dart';

/// Step 4 — GPS & Map Preview.
class GpsStep extends StatelessWidget {
  const GpsStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    return FormSectionCard(
      title: 'GPS & Map Preview',
      children: [
        GpsMapPreview(
          latitude: draft.latitude,
          longitude: draft.longitude,
          accuracyMeters: draft.accuracyMeters,
          isCapturing: controller.isCapturingLocation,
          onCapture: controller.captureLocation,
          onEnterManually: () => _enterManually(context),
        ),
      ],
    );
  }

  Future<void> _enterManually(BuildContext context) async {
    final result = await showModalBottomSheet<({double lat, double lng})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ManualCoordinatesSheet(
        initialLatitude: controller.draft.latitude,
        initialLongitude: controller.draft.longitude,
      ),
    );
    if (result != null) {
      controller.setCoordinatesManually(
        latitude: result.lat,
        longitude: result.lng,
      );
    }
  }
}
