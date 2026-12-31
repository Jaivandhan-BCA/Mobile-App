import 'dart:async';

import 'package:caresync/app/app.dart';
import 'package:caresync/core/config/app_flavor.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:caresync/core/config/secure_storage_service.dart';
import 'package:caresync/core/error/global_error_handler.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:caresync/core/network/supabase_provider.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shared bootstrap routine invoked by `main_dev.dart`, `main_staging.dart`,
/// and `main_prod.dart`.
Future<void> bootstrap({required AppFlavor flavor}) async {
  final envConfig = EnvConfig.fromEnvironment(flavor: flavor)
    ..ensureValidForProd();
  final logger = AppLogger(enabled: envConfig.enableLogging);

  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      GlobalErrorHandler.install(logger: logger);

      final secureStorage = FlutterSecureStorageService();
      final supabaseInitialized = await initializeSupabase(
        envConfig: envConfig,
        secureStorage: secureStorage,
        logger: logger,
      );

      final container = ProviderContainer(
        overrides: [
          envConfigProvider.overrideWithValue(envConfig),
          appLoggerProvider.overrideWithValue(logger),
          secureStorageServiceProvider.overrideWithValue(secureStorage),
          supabaseInitializedProvider.overrideWithValue(supabaseInitialized),
        ],
      );
      await container.read(appLockControllerProvider.notifier).initialize();

      runApp(
        UncontrolledProviderScope(
          container: container,
          child: const CareSyncApp(),
        ),
      );
    },
    (error, stackTrace) {
      logger.fatal(
        'Uncaught zoned error during app execution',
        error: error,
        stackTrace: stackTrace,
      );
    },
  );
}
