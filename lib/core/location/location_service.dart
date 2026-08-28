import 'package:geolocator/geolocator.dart';

/// Thin wrapper over geolocator for the GPS step (voluntary module).
///
/// Returns null when location services are off or permission is denied —
/// callers fall back gracefully; GPS capture must never block a registration.
class LocationService {
  const LocationService();

  Future<({double latitude, double longitude, double accuracy})?>
      currentFix() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
      return (
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
      );
    } catch (_) {
      return null;
    }
  }

  Future<String?> currentLocationLabel() async => null;
}
