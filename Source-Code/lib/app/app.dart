import 'package:caresync/app/router/app_router.dart';
import 'package:caresync/app/theme/app_theme.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget for CareSync configured with Riverpod, GoRouter, Material 3
/// theming, and lifecycle-driven App Lock.
class CareSyncApp extends ConsumerStatefulWidget {
  const CareSyncApp({super.key});

  @override
  ConsumerState<CareSyncApp> createState() => _CareSyncAppState();
}

class _CareSyncAppState extends ConsumerState<CareSyncApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      ref.read(appLockControllerProvider.notifier).lockIfEnabled();
    }
  }

  @override
  Widget build(BuildContext context) {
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
