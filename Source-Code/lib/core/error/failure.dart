import 'package:equatable/equatable.dart';

/// Base domain-layer failure returned across repository and use-case
/// boundaries.
///
/// Failures carry user-safe messages and optional error codes without leaking
/// raw stack traces or sensitive backend details into the presentation layer.
sealed class Failure extends Equatable {
  const Failure({
    required this.message,
    this.code,
  });

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

final class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = 'Network connection unavailable. Please try again.',
    super.code,
  });
}

final class ServerFailure extends Failure {
  const ServerFailure({
    super.message = 'The service encountered an error. Please try again.',
    this.statusCode,
    super.code,
  });

  final int? statusCode;

  @override
  List<Object?> get props => [message, code, statusCode];
}

final class AuthFailure extends Failure {
  const AuthFailure({
    super.message = 'Authentication failed. Please sign in again.',
    super.code,
  });
}

final class StorageFailure extends Failure {
  const StorageFailure({
    super.message = 'Unable to access local device storage.',
    super.code,
  });
}

final class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
    super.code,
  });
}

final class ConfigurationFailure extends Failure {
  const ConfigurationFailure({
    required super.message,
    super.code,
  });
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({
    super.message = 'An unexpected error occurred.',
    super.code,
  });
}
