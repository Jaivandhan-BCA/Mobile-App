/// Base exception thrown by the data layer before being mapped into a domain
/// `Failure`.
sealed class AppException implements Exception {
  const AppException({
    required this.message,
    this.code,
    this.cause,
    this.stackTrace,
  });

  final String message;
  final String? code;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() =>
      'AppException(code: $code, message: $message, cause: $cause)';
}

/// Thrown when a remote network request fails or times out.
final class NetworkException extends AppException {
  const NetworkException({
    required super.message,
    super.code,
    super.cause,
    super.stackTrace,
  });
}

/// Thrown when a backend/API returns an error response.
final class ServerException extends AppException {
  const ServerException({
    required super.message,
    this.statusCode,
    super.code,
    super.cause,
    super.stackTrace,
  });

  final int? statusCode;
}

/// Thrown when authentication or authorization fails.
final class AuthException extends AppException {
  const AuthException({
    required super.message,
    super.code,
    super.cause,
    super.stackTrace,
  });
}

/// Thrown when local database or secure storage operations fail.
final class StorageException extends AppException {
  const StorageException({
    required super.message,
    super.code,
    super.cause,
    super.stackTrace,
  });
}

/// Thrown when input validation or schema decoding fails.
final class ValidationException extends AppException {
  const ValidationException({
    required super.message,
    super.code,
    super.cause,
    super.stackTrace,
  });
}

/// Thrown when required environment or service configuration is invalid.
final class ConfigurationException extends AppException {
  const ConfigurationException({
    required super.message,
    super.code,
    super.cause,
    super.stackTrace,
  });
}
