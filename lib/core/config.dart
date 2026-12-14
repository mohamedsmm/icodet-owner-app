/// Build-time configuration. Flavors pass these with --dart-define.
class AppConfig {
  const AppConfig._();

  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'https://pos.icodet.net/api/application-integration',
  );

  /// Every amount the owner sees is in Egyptian pounds.
  static const String currency = 'ج.م';

  static const String flavor =
      String.fromEnvironment('FLAVOR', defaultValue: 'staging');

  /// Demo sign-in is offered on staging/debug builds only.
  static const bool allowDemoLogin =
      bool.fromEnvironment('ALLOW_DEMO', defaultValue: true);

  /// Forces every owner endpoint to its mock, for UI work with no backend.
  static const bool forceMockOwnerApi =
      bool.fromEnvironment('FORCE_MOCK', defaultValue: false);

  /// Push notifications. Turned off automatically when Firebase cannot start
  /// (no google-services.json yet); `--dart-define=ENABLE_FCM=false` disables
  /// the layer even after the project exists.
  static const bool notificationsEnabled =
      bool.fromEnvironment('ENABLE_FCM', defaultValue: true);

  /// The owner endpoints are still being deployed; a 404 on them falls back
  /// to the mock and the UI shows a "demo data" badge until they are live.
  static const bool mockOnMissingRoute = true;
}
