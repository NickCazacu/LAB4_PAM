/// Address of the REST API used by the app.
///
/// Endpoints (read-only, HTTP GET):
///   GET {baseUrl}/feed          - data for the Home screen
///   GET {baseUrl}/feed/details  - data for the appointment details screen
///
/// Another address can be passed at build time:
///   flutter run --dart-define=API_BASE_URL=https://example.com/lab2026/v2
abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://test-api-jlbn.onrender.com/lab2026/v2',
  );

  /// The API is hosted on Render's free tier: after a period without traffic
  /// the server "sleeps" and the first request can take up to ~50 s while it
  /// wakes up, so the timeout is generous.
  static const timeout = Duration(seconds: 60);
}
