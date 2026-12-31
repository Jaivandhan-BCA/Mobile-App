import 'dart:async';
import 'dart:io';

import 'package:caresync/core/error/app_exception.dart';
import 'package:caresync/core/error/error_mapper.dart';
import 'package:caresync/core/error/failure.dart';
import 'package:caresync/core/error/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

void main() {
  group('Result', () {
    test('Success exposes value and transforms with map', () {
      const result = Success<int>(21);
      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.dataOrNull, 21);
      expect(result.failureOrNull, isNull);
      expect(result.map((v) => v * 2), const Success<int>(42));
      expect(
        result.fold(onSuccess: (v) => '$v', onFailure: (_) => 'err'),
        '21',
      );
    });

    test('Err exposes failure and propagates through map', () {
      const failure = NetworkFailure();
      const result = Err<int>(failure);
      expect(result.isSuccess, isFalse);
      expect(result.isFailure, isTrue);
      expect(result.dataOrNull, isNull);
      expect(result.failureOrNull, failure);
      expect(result.map((v) => v * 2), const Err<int>(failure));
      expect(
        result.fold(onSuccess: (v) => '$v', onFailure: (f) => f.message),
        failure.message,
      );
    });
  });

  group('mapExceptionToFailure', () {
    test('maps typed AppExceptions to matching Failures', () {
      expect(
        mapExceptionToFailure(const NetworkException(message: 'offline')),
        const NetworkFailure(message: 'offline'),
      );
      expect(
        mapExceptionToFailure(
          const ServerException(message: 'bad gateway', statusCode: 502),
        ),
        const ServerFailure(message: 'bad gateway', statusCode: 502),
      );
      expect(
        mapExceptionToFailure(const AuthException(message: 'denied')),
        const AuthFailure(message: 'denied'),
      );
      expect(
        mapExceptionToFailure(const StorageException(message: 'disk full')),
        const StorageFailure(message: 'disk full'),
      );
      expect(
        mapExceptionToFailure(const ValidationException(message: 'invalid')),
        const ValidationFailure(message: 'invalid'),
      );
      expect(
        mapExceptionToFailure(
          const ConfigurationException(message: 'missing key'),
        ),
        const ConfigurationFailure(message: 'missing key'),
      );
    });

    test('maps platform and Supabase exceptions cleanly', () {
      expect(
        mapExceptionToFailure(const SocketException('unreachable')),
        const NetworkFailure(),
      );
      expect(
        mapExceptionToFailure(TimeoutException('timed out')),
        const NetworkFailure(),
      );
      expect(
        mapExceptionToFailure(const FormatException('bad json')),
        const ValidationFailure(message: 'bad json'),
      );
      expect(
        mapExceptionToFailure(const supabase.AuthException('jwt expired')),
        const AuthFailure(message: 'jwt expired'),
      );
      expect(
        mapExceptionToFailure(
          const supabase.PostgrestException(
            message: 'rls error',
            code: '42501',
          ),
        ),
        const ServerFailure(message: 'rls error', code: '42501'),
      );
      expect(
        mapExceptionToFailure(StateError('boom')),
        const UnexpectedFailure(),
      );
    });
  });
}
