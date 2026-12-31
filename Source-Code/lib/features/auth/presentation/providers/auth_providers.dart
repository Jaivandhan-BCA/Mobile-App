import 'package:caresync/core/config/secure_storage_service.dart';
import 'package:caresync/core/error/result.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:caresync/core/network/supabase_provider.dart';
import 'package:caresync/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:caresync/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:caresync/features/auth/data/services/app_lock_service.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final supabaseAuthDataSourceProvider = Provider<SupabaseAuthDataSource?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return SupabaseAuthDataSource(client);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepository(
    dataSource: ref.watch(supabaseAuthDataSourceProvider),
    secureStorage: ref.watch(secureStorageServiceProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

final authStateStreamProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).watchAuthState();
});

final currentAuthStateProvider = Provider<AuthState>((ref) {
  final asyncState = ref.watch(authStateStreamProvider);
  return asyncState.when(
    data: (state) => state,
    loading: () => const AuthLoading(),
    error: (_, _) => const AuthUnauthenticated(),
  );
});

final appLockServiceProvider = Provider<AppLockService>((ref) {
  return AppLockService(secureStorage: ref.watch(secureStorageServiceProvider));
});

/// Manages local PIN / biometric App Lock state.
class AppLockController extends Notifier<AppLockState> {
  @override
  AppLockState build() => const AppLockState.initial();

  AppLockService get _service => ref.read(appLockServiceProvider);

  Future<void> initialize() async {
    state = await _service.loadInitialState();
  }

  Future<void> enablePin({
    required String pin,
    bool enableBiometrics = false,
  }) async {
    await _service.setPin(pin: pin, enableBiometrics: enableBiometrics);
    final bioAvailable = await _service.canCheckBiometrics();
    state = AppLockState(
      isEnabled: true,
      isLocked: false,
      biometricsEnabled: enableBiometrics && bioAvailable,
      biometricsAvailable: bioAvailable,
    );
  }

  Future<bool> unlockWithPin(String pin) async {
    if (state.isTemporarilyBlocked) return false;

    final valid = await _service.verifyPin(pin);
    if (valid) {
      state = state.copyWith(
        isLocked: false,
        failedAttempts: 0,
        clearLockedUntil: true,
      );
      return true;
    }

    final attempts = state.failedAttempts + 1;
    final blockedUntil = attempts >= AppLockService.maxAttemptsBeforeCooldown
        ? DateTime.now().add(AppLockService.cooldownDuration)
        : null;

    state = state.copyWith(failedAttempts: attempts, lockedUntil: blockedUntil);
    return false;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!state.biometricsEnabled || !state.biometricsAvailable) {
      return false;
    }
    final authenticated = await _service.authenticateWithBiometrics();
    if (authenticated) {
      state = state.copyWith(
        isLocked: false,
        failedAttempts: 0,
        clearLockedUntil: true,
      );
    }
    return authenticated;
  }

  void lockIfEnabled() {
    if (state.isEnabled && !state.isLocked) {
      state = state.copyWith(isLocked: true);
    }
  }

  Future<void> setBiometricsEnabled({required bool enabled}) async {
    if (!state.isEnabled) return;
    await _service.setBiometricsEnabled(enabled: enabled);
    state = state.copyWith(biometricsEnabled: enabled);
  }

  Future<void> disable() async {
    await _service.clearAppLock();
    state = state.copyWith(
      isEnabled: false,
      isLocked: false,
      biometricsEnabled: false,
      failedAttempts: 0,
      clearLockedUntil: true,
    );
  }
}

final appLockControllerProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

/// Handles imperative authentication actions with loading and error tracking.
class AuthActionController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<Result<AuthState>> signIn({
    required String email,
    required String password,
  }) => _run(() => _repo.signIn(email: email, password: password));

  Future<Result<AuthState>> signUp({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  }) => _run(
    () => _repo.signUp(
      email: email,
      password: password,
      fullName: fullName,
      role: role,
    ),
  );

  Future<Result<void>> signOut() async {
    final result = await _run(_repo.signOut);
    if (result.isSuccess) {
      await ref.read(appLockControllerProvider.notifier).disable();
    }
    return result;
  }

  Future<Result<void>> resendVerificationEmail({required String email}) =>
      _run(() => _repo.resendVerificationEmail(email: email));

  Future<Result<void>> sendPasswordResetEmail({required String email}) =>
      _run(() => _repo.sendPasswordResetEmail(email: email));

  Future<Result<void>> updatePassword({required String newPassword}) async {
    final result = await _run(
      () => _repo.updatePassword(newPassword: newPassword),
    );
    return result.map((_) {});
  }

  Future<Result<AuthState>> refreshSession() => _run(_repo.refreshSession);

  Future<Result<T>> _run<T>(Future<Result<T>> Function() action) async {
    state = const AsyncLoading();
    final result = await action();
    state = result.fold(
      onSuccess: (_) => const AsyncData(null),
      onFailure: (f) => AsyncError(f, StackTrace.current),
    );
    return result;
  }
}

final authActionControllerProvider =
    NotifierProvider<AuthActionController, AsyncValue<void>>(
      AuthActionController.new,
    );
