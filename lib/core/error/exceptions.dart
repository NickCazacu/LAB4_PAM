/// Exceptions thrown by the data layer (HTTP client, data sources).
///
/// They never reach the UI: repositories translate them into `Failure`s.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No connection, DNS error, timeout - the server could not be reached.
class NetworkException extends AppException {
  const NetworkException(super.message);
}

/// The server answered with a non-2xx status code.
class ServerException extends AppException {
  const ServerException(super.message, {required this.statusCode});

  final int statusCode;
}

/// The response body is not the JSON we expected.
class ParsingException extends AppException {
  const ParsingException(super.message);
}
