import 'package:flutter/material.dart';

import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/photo_capture_card.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Step 2 — Citizen Photograph.
class PhotographStep extends StatelessWidget {
  const PhotographStep({super.key, required this.controller});

  final CitizenRegistrationController controller;

  @override
  Widget build(BuildContext context) {
    return FormSectionCard(
      title: 'Citizen Photograph',
      children: [
        const FieldLabel('Photo Capture'),
        const SizedBox(height: 12),
        PhotoCaptureCard(
          status: controller.photoStatus,
          onTakePhoto: controller.takePhoto,
          onUsePhoto: controller.useCapturedPhoto,
          onRetake: controller.retakePhoto,
          onReplace: controller.replacePhoto,
        ),
        const SizedBox(height: 16),
        const PhotoGuidelines(),
      ],
    );
  }
}
