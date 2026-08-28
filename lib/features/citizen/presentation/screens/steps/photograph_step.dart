import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/media/image_picker_service.dart';
import '../../../../../shared/widgets/form_section_card.dart';
import '../../../../../shared/widgets/photo_capture_card.dart';
import '../../controllers/citizen_registration_controller.dart';

/// Step (Citizen Photograph): captures a portrait via camera or gallery.
class PhotographStep extends StatelessWidget {
  const PhotographStep({
    super.key,
    required this.controller,
    this.imagePicker,
  });

  final CitizenRegistrationController controller;

  /// Injected so tests can supply a fake; defaults to the real plugin service.
  final ImagePickerService? imagePicker;

  @override
  Widget build(BuildContext context) {
    return FormSectionCard(
      title: 'Citizen Photograph',
      children: [
        const FieldLabel('Photo Capture'),
        const SizedBox(height: 12),
        PhotoCaptureCard(
          status: controller.photoStatus,
          image: controller.capturedImage,
          onTakePhoto: () => _chooseSource(context),
          onUsePhoto: controller.useCapturedPhoto,
          onRetake: controller.retakePhoto,
          onReplace: () => _chooseSource(context),
        ),
        const SizedBox(height: 16),
        const PhotoGuidelines(),
      ],
    );
  }

  Future<void> _chooseSource(BuildContext context) async {
    final source = await showModalBottomSheet<_PhotoSource>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const _SourceSheet(),
    );
    if (source == null) return;

    final picker = imagePicker ?? ImagePickerService();
    String? path;
    try {
      path = source == _PhotoSource.camera
          ? await picker.pickFromCamera()
          : await picker.pickFromGallery();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open ${source.name}: $e')),
        );
      }
      return;
    }

    if (path != null) {
      controller.setCapturedImage(path);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No photo selected.')),
      );
    }
  }
}

enum _PhotoSource { camera, gallery }

class _SourceSheet extends StatelessWidget {
  const _SourceSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.photo_camera, color: AppColors.navy),
            title: const Text('Take Photo'),
            onTap: () => Navigator.of(context).pop(_PhotoSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library, color: AppColors.navy),
            title: const Text('Upload from Gallery'),
            onTap: () => Navigator.of(context).pop(_PhotoSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
