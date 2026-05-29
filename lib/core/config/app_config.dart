enum AppFlavor {
  development,
  staging,
  production,
}

class AppConfig {
  const AppConfig._();

  static const String appName = 'Platform Mobile';
  static const AppFlavor flavor = AppFlavor.development;
}
