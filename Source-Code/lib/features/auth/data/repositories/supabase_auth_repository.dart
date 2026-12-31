import 'package:caresync/core/config/secure_storage_service.dart';
import 'package:caresync/core/error/error_mapper.dart';
import 'package:caresync/core/error/failure.dart';
import 'package:caresync/core/error/result.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:caresync/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/domain/entities/auth_user.dart';
import 'package:caresync/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Supabase-backed implementation of [AuthRepository].
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    required SupabaseAuthDataSource? dataSource,
    required SecureStorageService secureStorage,
    required AppLogger logger,
  }) : _dataSource = dataSource,
       _secureStorage = secureStorage,
       _logger = logger;

  final SupabaseAuthDataSource? _dataSource;
  final SecureStorageService _secureStorage;
  final AppLogger _logger;

  static const String _supabaseSessionKey = 'caresync_supabase_session';

  @override
  Stream<AuthState> watchAuthState() async* {
    final ds = _dataSource;
    if (ds == null) {
      yield const AuthUnauthenticated();
      return;
    }

    yield await ds.resolveCurrentAuthState();

    await for (final event in ds.onAuthStateChange) {
      final isRecovery = event.event == sb.AuthChangeEvent.passwordRecovery;
      yield await ds.resolveCurrentAuthState(isPasswordRecovery: isRecovery);
    }
  }

  @override
  Future<Result<AuthState>> getCurrentAuthState() async {
    final ds = _dataSource;
    if (ds == null) return const Success(AuthUnauthenticated());

    try {
      final state = await ds.resolveCurrentAuthState();
      return Success(state);
    } on Object catch (error, stackTrace) {
      _logger.error(
        'Failed to resolve current auth state',
        error: error,
        stackTrace: stackTrace,
      );
      return Err(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<AuthState>> signUp({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  }) async {
    final ds = _dataSource;
    if (ds == null) {
      return const Err(
        ConfigurationFailure(
          message: 'Supabase is not configured for this environment.',
        ),
      );
    }

    try {
      final state = await ds.signUp(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
      );
      return Success(state);
    } on Object catch (error, stackTrace) {
      _logger.warning('Sign-up failed', error: error, stackTrace: stackTrace);
      return Err(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<AuthState>> signIn({
    required String email,
    required String password,
  }) async {
    final ds = _dataSource;
    if (ds == null) {
      return const Err(
        ConfigurationFailure(
          message: 'Supabase is not configured for this environment.',
        ),
      );
    }

    try {
      final state = await ds.signIn(email: email, password: password);
      return Success(state);
    } on Object catch (error, stackTrace) {
      _logger.warning('Sign-in failed', error: error, stackTrace: stackTrace);
      return Err(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _dataSource?.signOut();
      await _secureStorage.delete(_supabaseSessionKey);
      return const Success(null);
    } on Object catch (error, stackTrace) {
      _logger.error('Sign-out failed', error: error, stackTrace: stackTrace);
      return Err(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<void>> resendVerificationEmail({required String email}) async {
    final ds = _dataSource;
    if (ds == null) {
      return const Err(
        ConfigurationFailure(
          message: 'Supabase is not configured for this environment.',
        ),
      );
    }

    try {
      await ds.resendVerificationEmail(email: email);
      return const Success(null);
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'Resend verification email failed',
        error: error,
        stackTrace: stackTrace,
      );
      return Err(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<void>> sendPasswordResetEmail({required String email}) async {
    final ds = _dataSource;
    if (ds == null) {
      return const Err(
        ConfigurationFailure(
          message: 'Supabase is not configured for this environment.',
        ),
      );
    }

    try {
      await ds.sendPasswordResetEmail(email: email);
      return const Success(null);
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'Password reset email failed',
        error: error,
        stackTrace: stackTrace,
      );
      return Err(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<AuthUser>> updatePassword({required String newPassword}) async {
    final ds = _dataSource;
    if (ds == null) {
      return const Err(
        ConfigurationFailure(
          message: 'Supabase is not configured for this environment.',
        ),
      );
    }

    try {
      final user = await ds.updatePassword(newPassword: newPassword);
      return Success(user);
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'Password update failed',
        error: error,
        stackTrace: stackTrace,
      );
      return Err(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<AuthState>> refreshSession() async {
    final ds = _dataSource;
    if (ds == null) return const Success(AuthUnauthenticated());

    try {
      final state = await ds.refreshSession();
      return Success(state);
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'Session refresh failed',
        error: error,
        stackTrace: stackTrace,
      );
      return Err(mapExceptionToFailure(error));
    }
  }
}
