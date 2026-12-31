import 'dart:async';
import 'dart:io';

import 'package:caresync/core/error/app_exception.dart';
import 'package:caresync/core/error/failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// Converts data-layer and platform exceptions into user-safe domain
/// [Failure] instances.
Failure mapExceptionToFailure(Object error) {
  if (error is Failure) return error;

  if (error is AppException) {
    return switch (error) {
      NetworkException(:final message, :final code) => NetworkFailure(
          message: message,
          code: code,
        ),
      ServerException(:final message, :final code, :final statusCode) =>
        ServerFailure(
          message: message,
          code: code,
          statusCode: statusCode,
        ),
      AuthException(:final message, :final code) => AuthFailure(
          message: message,
          code: code,
        ),
      StorageException(:final message, :final code) => StorageFailure(
          message: message,
          code: code,
        ),
      ValidationException(:final message, :final code) => ValidationFailure(
          message: message,
          code: code,
        ),
      ConfigurationException(:final message, :final code) =>
        ConfigurationFailure(
          message: message,
          code: code,
        ),
    };
  }

  if (error is supabase.AuthException) {
    return AuthFailure(message: error.message, code: error.code);
  }

  if (error is supabase.PostgrestException) {
    return ServerFailure(message: error.message, code: error.code);
  }

  if (error is SocketException || error is TimeoutException) {
    return const NetworkFailure();
  }

  if (error is FormatException) {
    return ValidationFailure(message: error.message);
  }

  return const UnexpectedFailure();
}
