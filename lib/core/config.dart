/// Build-time configuration. Flavors pass these with --dart-define.
class AppConfig {
  const AppConfig._();

  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'https://pos.icodet.net/api/application-integration',
  );

  static const String flavor =
      String.fromEnvironment('FLAVOR', defaultValue: 'staging');

  /// Demo sign-in is offered on staging/debug builds only.
  static const bool allowDemoLogin =
      bool.fromEnvironment('ALLOW_DEMO', defaultValue: true);

  /// Forces every owner endpoint to its mock, for UI work with no backend.
  static const bool forceMockOwnerApi =
      bool.fromEnvironment('FORCE_MOCK', defaultValue: false);

  /// The owner endpoints are still being deployed; a 404 on them falls back
  /// to the mock and the UI shows a "demo data" badge until they are live.
  static const bool mockOnMissingRoute = true;
}
