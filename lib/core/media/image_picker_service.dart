import 'package:image_picker/image_picker.dart';

/// Thin wrapper around the `image_picker` plugin so the rest of the app depends
/// on this small interface instead of the plugin directly. Returns the picked
/// file path, or null if the user cancels.
class ImagePickerService {
  ImagePickerService();

  final ImagePicker _picker = ImagePicker();

  /// Images are downscaled/compressed to keep offline storage light and stay
  /// within the 5 MB capture guideline.
  static const double _maxWidth = 1080;
  static const int _quality = 85;

  Future<String?> pickFromCamera() => _pick(ImageSource.camera);

  Future<String?> pickFromGallery() => _pick(ImageSource.gallery);

  Future<String?> _pick(ImageSource source) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      maxWidth: _maxWidth,
      imageQuality: _quality,
    );
    return file?.path;
  }
}
