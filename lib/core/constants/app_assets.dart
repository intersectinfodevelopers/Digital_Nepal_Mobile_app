/// Centralised registry of bundled asset paths.
///
/// Reference assets through these constants instead of hard-coding string
/// literals at call sites — it keeps paths in one place and makes renames safe.
class AppAssets {
  AppAssets._();

  static const String _images = 'assets/images';
  static const String _icons = 'assets/icons';

  /// Flag of Nepal used on the splash screen.
  static const String nepalFlag = '$_images/flag.png';

  /// Government of Nepal emblem (SVG).
  static const String governmentIcon = '$_icons/government.svg';

  // --- Bottom navigation icons (SVG) ------------------------------------

  static const String navDashboard = '$_icons/dashboard.svg';
  static const String navCitizen = '$_icons/citizen.svg';
  static const String navMap = '$_icons/map-pin-alt-svgrepo-com.svg';
  static const String navServices = '$_icons/services.svg';
  static const String navProfile = '$_icons/profile.svg';
}
