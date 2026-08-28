import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'dashed_border_box.dart';

/// Lifecycle of the citizen-photograph capture flow.
enum PhotoCaptureStatus {
  /// Nothing captured yet — show the drop zone and the "Take Photo" action.
  empty,

  /// A photo was taken and is awaiting confirmation (Use Photo / Retake).
  preview,

  /// The photo has been confirmed and stored.
  confirmed,
}

/// Photo-capture panel that renders the empty / preview / confirmed states from
/// the "Citizen Photograph" designs.
///
/// The widget is source-agnostic: it draws [image] when one is supplied and
/// falls back to a neutral placeholder otherwise, so it works before a real
/// camera/gallery plugin (e.g. image_picker) is wired into the callbacks.
class PhotoCaptureCard extends StatelessWidget {
  const PhotoCaptureCard({
    super.key,
    required this.status,
    required this.onTakePhoto,
    required this.onUsePhoto,
    required this.onRetake,
    required this.onReplace,
    this.image,
    this.maxSizeLabel = 'Maximum file size: 5MB (JPG, PNG)',
  });

  final PhotoCaptureStatus status;
  final ImageProvider? image;
  final String maxSizeLabel;

  final VoidCallback onTakePhoto;
  final VoidCallback onUsePhoto;
  final VoidCallback onRetake;
  final VoidCallback onReplace;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      PhotoCaptureStatus.empty => _EmptyState(
          maxSizeLabel: maxSizeLabel,
          onTakePhoto: onTakePhoto,
        ),
      PhotoCaptureStatus.preview => _PreviewState(
          image: image,
          onUsePhoto: onUsePhoto,
          onRetake: onRetake,
        ),
      PhotoCaptureStatus.confirmed => _ConfirmedState(onReplace: onReplace),
    };
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.maxSizeLabel, required this.onTakePhoto});

  final String maxSizeLabel;
  final VoidCallback onTakePhoto;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTakePhoto,
          behavior: HitTestBehavior.opaque,
          child: DashedBorderBox(
            child: SizedBox(
              height: 230,
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.photo_camera,
                        color: AppColors.white, size: 24),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Take photo or upload',
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    maxSizeLabel,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: onTakePhoto,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.navy,
            foregroundColor: AppColors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            'Take Photo',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _PreviewState extends StatelessWidget {
  const _PreviewState({
    required this.image,
    required this.onUsePhoto,
    required this.onRetake,
  });

  final ImageProvider? image;
  final VoidCallback onUsePhoto;
  final VoidCallback onRetake;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 230,
            width: double.infinity,
            color: AppColors.surface,
            child: image != null
                ? Image(image: image!, fit: BoxFit.cover)
                : const Center(
                    child: Icon(Icons.person, size: 90, color: AppColors.textMuted),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: onUsePhoto,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: AppColors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Use Photo',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: onRetake,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: AppColors.navy),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Retake',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }
}

class _ConfirmedState extends StatelessWidget {
  const _ConfirmedState({required this.onReplace});

  final VoidCallback onReplace;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const DashedBorderBox(
          child: SizedBox(
            height: 230,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: AppColors.success, size: 44),
                SizedBox(height: 10),
                Text(
                  'Photo Captured',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: onReplace,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.navy,
            side: const BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Replace Photo',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

/// The "Photo Guidelines" checklist box shown beneath the capture panel.
class PhotoGuidelines extends StatelessWidget {
  const PhotoGuidelines({
    super.key,
    this.title = 'Photo Guidelines',
    this.items = const [
      'Face clearly visible',
      'Good lighting',
      'Neutral expression',
      'No sunglasses',
    ],
  });

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(Icons.check, size: 16, color: AppColors.success),
                  const SizedBox(width: 8),
                  Text(
                    item,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
