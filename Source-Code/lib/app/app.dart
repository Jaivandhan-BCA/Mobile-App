import 'package:caresync/app/router/app_router.dart';
import 'package:caresync/app/theme/app_theme.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget for CareSync configured with Riverpod, GoRouter, and Material 3
/// theming.
class CareSyncApp extends ConsumerWidget {
  const CareSyncApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envConfigProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: env.flavor.displayName,
      debugShowCheckedModeBanner: env.flavor.isDev,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: router,
    );
  }
}
