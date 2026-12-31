import 'dart:ui';

import 'package:caresync/core/logging/app_logger.dart';
import 'package:flutter/foundation.dart';

/// Installs global framework and platform error handlers so uncaught errors are
/// consistently logged (and ready for a crash-reporting sink later).
abstract final class GlobalErrorHandler {
  static void install({required AppLogger logger}) {
    FlutterError.onError = (details) {
      logger.error(
        'Uncaught Flutter framework error',
        error: details.exception,
        stackTrace: details.stack,
      );
      if (kDebugMode) {
        FlutterError.presentError(details);
      }
    };

    PlatformDispatcher.instance.onError = (error, stackTrace) {
      logger.fatal(
        'Uncaught asynchronous platform error',
        error: error,
        stackTrace: stackTrace,
      );
      return true;
    };
  }
}
