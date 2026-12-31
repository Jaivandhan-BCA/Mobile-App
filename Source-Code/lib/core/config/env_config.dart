import 'package:caresync/core/config/app_flavor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Immutable runtime environment configuration loaded via `--dart-define` or
/// `--dart-define-from-file`.
///
/// Secrets are never hardcoded in source control and must be supplied at build
/// or run time. Never place a Supabase `service_role` key in client builds.
class EnvConfig {
  const EnvConfig({
    required this.flavor,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.apiBaseUrl,
    required this.enableLogging,
  });

  /// Builds configuration from compile-time Dart environment defines.
  factory EnvConfig.fromEnvironment({required AppFlavor flavor}) {
    const rawSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const rawSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    const rawApiBaseUrl = String.fromEnvironment('API_BASE_URL');
    const rawEnableLogging = String.fromEnvironment('ENABLE_LOGGING');

    final enableLogging = rawEnableLogging.isEmpty
        ? !flavor.isProd
        : rawEnableLogging.toLowerCase() == 'true';

    return EnvConfig(
      flavor: flavor,
      supabaseUrl: rawSupabaseUrl.trim(),
      supabaseAnonKey: rawSupabaseAnonKey.trim(),
      apiBaseUrl: rawApiBaseUrl.trim(),
      enableLogging: enableLogging,
    );
  }

  final AppFlavor flavor;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String apiBaseUrl;
  final bool enableLogging;

  /// Returns `true` when Supabase URL and anon key are both present and look
  /// valid for client initialization.
  bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      _isHttpsUri(supabaseUrl);

  /// Validates required configuration values for the current [flavor].
  ///
  /// Returns a list of human-readable configuration issues. An empty list
  /// indicates the configuration is complete and valid.
  List<String> validate() {
    final issues = <String>[];

    if (supabaseUrl.isEmpty) {
      issues.add('SUPABASE_URL is missing.');
    } else if (!_isHttpsUri(supabaseUrl)) {
      issues.add('SUPABASE_URL must be a valid HTTPS URL.');
    }

    if (supabaseAnonKey.isEmpty) {
      issues.add('SUPABASE_ANON_KEY is missing.');
    }

    if (apiBaseUrl.isNotEmpty && !_isHttpsUri(apiBaseUrl)) {
      issues.add('API_BASE_URL must be a valid HTTPS URL.');
    }

    return issues;
  }

  /// Asserts that configuration is valid for production builds.
  ///
  /// Throws a [StateError] if required production values are missing or
  /// insecure so misconfigured release builds fail fast.
  void ensureValidForProd() {
    if (!flavor.isProd) return;
    final issues = validate();
    if (issues.isNotEmpty) {
      throw StateError(
        'Invalid production configuration: ${issues.join(' ')}',
      );
    }
  }

  static bool _isHttpsUri(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }
}

/// Provides the active [EnvConfig]. Must be overridden in `ProviderScope` by
/// `bootstrap()`.
final envConfigProvider = Provider<EnvConfig>(
  (ref) => throw UnimplementedError(
    'envConfigProvider must be overridden in ProviderScope.',
  ),
);
