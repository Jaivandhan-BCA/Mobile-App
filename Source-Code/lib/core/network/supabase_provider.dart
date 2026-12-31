import 'package:caresync/core/config/env_config.dart';
import 'package:caresync/core/config/secure_storage_service.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Secure local storage adapter for Supabase auth sessions backed by
/// [SecureStorageService] (Android Keystore / iOS Keychain).
class SecureSupabaseLocalStorage extends LocalStorage {
  SecureSupabaseLocalStorage(this._secureStorage);

  final SecureStorageService _secureStorage;

  static const String _sessionKey = 'caresync_supabase_session';

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() => _secureStorage.read(_sessionKey);

  @override
  Future<bool> hasAccessToken() async =>
      await _secureStorage.read(_sessionKey) != null;

  @override
  Future<void> persistSession(String persistSessionString) =>
      _secureStorage.write(key: _sessionKey, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _secureStorage.delete(_sessionKey);
}

/// Initializes Supabase when valid environment configuration is provided.
///
/// Returns `true` when initialization succeeds, or `false` when skipped
/// (for example in local `dev` runs without `--dart-define-from-file`).
Future<bool> initializeSupabase({
  required EnvConfig envConfig,
  required SecureStorageService secureStorage,
  required AppLogger logger,
}) async {
  if (!envConfig.hasSupabaseConfig) {
    logger.warning(
      'Supabase configuration missing or invalid for ${envConfig.flavor.name}; '
      'skipping Supabase initialization.',
    );
    return false;
  }

  await Supabase.initialize(
    url: envConfig.supabaseUrl,
    publishableKey: envConfig.supabaseAnonKey,
    authOptions: FlutterAuthClientOptions(
      localStorage: SecureSupabaseLocalStorage(secureStorage),
    ),
    debug: envConfig.isDebugLoggingEnabled,
  );
  logger.info('Supabase initialized for flavor: ${envConfig.flavor.name}.');
  return true;
}

extension on EnvConfig {
  bool get isDebugLoggingEnabled => flavor.isDev && enableLogging;
}

/// Indicates whether Supabase was initialized during app bootstrap.
final supabaseInitializedProvider = Provider<bool>((ref) => false);

/// Exposes the initialized [SupabaseClient], or `null` if Supabase was not
/// configured for the active environment.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  final isInitialized = ref.watch(supabaseInitializedProvider);
  if (!isInitialized) return null;
  return Supabase.instance.client;
});
