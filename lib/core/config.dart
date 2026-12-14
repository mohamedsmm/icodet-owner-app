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

  /// Mock data at all: demo sessions and the 404 fallback below.
  ///
  /// Off unless a build asks for it. It is a compile-time constant on purpose:
  /// with it false the mock layer and its sample payloads are unreachable, and
  /// a production build drops them instead of shipping fake numbers behind a
  /// flag somebody might flip.
  static const bool allowMockData =
      bool.fromEnvironment('ALLOW_MOCK', defaultValue: false);

  /// Demo sign-in is offered on staging builds only, and only where mock data
  /// is allowed in the first place.
  static const bool allowDemoLogin =
      bool.fromEnvironment('ALLOW_DEMO', defaultValue: false) && allowMockData;

  /// Forces every owner endpoint to its mock, for UI work with no backend.
  static const bool forceMockOwnerApi =
      bool.fromEnvironment('FORCE_MOCK', defaultValue: false) && allowMockData;

  /// Push notifications. Turned off automatically when Firebase cannot start
  /// (no google-services.json yet); `--dart-define=ENABLE_FCM=false` disables
  /// the layer even after the project exists.
  static const bool notificationsEnabled =
      bool.fromEnvironment('ENABLE_FCM', defaultValue: true);

  /// A 404 on an owner endpoint falls back to the mock only in a build that
  /// allows mock data; in production it is a plain failure the screen shows.
  static const bool mockOnMissingRoute = allowMockData;
}
