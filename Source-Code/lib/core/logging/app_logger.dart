import 'package:caresync/core/config/env_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

/// Environment-aware logging wrapper.
///
/// Logs are suppressed in production builds unless explicitly enabled via
/// `ENABLE_LOGGING=true`, and sensitive payloads should never be passed to
/// log messages.
class AppLogger {
  AppLogger({required bool enabled})
      : _enabled = enabled,
        _logger = Logger(
          level: enabled ? Level.debug : Level.off,
          printer: PrettyPrinter(
            methodCount: 0,
            errorMethodCount: 8,
            lineLength: 100,
          ),
        );

  final bool _enabled;
  final Logger _logger;

  void debug(String message) {
    if (!_enabled) return;
    _logger.d(message);
  }

  void info(String message) {
    if (!_enabled) return;
    _logger.i(message);
  }

  void warning(String message, {Object? error, StackTrace? stackTrace}) {
    if (!_enabled) return;
    _logger.w(message, error: error, stackTrace: stackTrace);
  }

  void error(String message, {Object? error, StackTrace? stackTrace}) {
    if (!_enabled) return;
    _logger.e(message, error: error, stackTrace: stackTrace);
  }

  void fatal(String message, {Object? error, StackTrace? stackTrace}) {
    if (!_enabled) return;
    _logger.f(message, error: error, stackTrace: stackTrace);
  }
}

/// Provides the shared [AppLogger] configured from [envConfigProvider].
final appLoggerProvider = Provider<AppLogger>((ref) {
  final env = ref.watch(envConfigProvider);
  return AppLogger(enabled: env.enableLogging);
});
