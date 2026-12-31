import 'package:caresync/app/router/app_routes.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:caresync/core/network/supabase_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Application [GoRouter] skeleton exposed through Riverpod so auth guards
/// and feature routes can be composed cleanly as modules are added.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.homePath,
    routes: [
      GoRoute(
        path: AppRoutes.homePath,
        name: AppRoutes.homeName,
        builder: (context, state) => const _FoundationShellPage(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No route matched "${state.uri}".',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
});

/// Minimal startup shell confirming flavor and infrastructure wiring without
/// implementing any product features.
class _FoundationShellPage extends ConsumerWidget {
  const _FoundationShellPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envConfigProvider);
    final supabaseReady = ref.watch(supabaseInitializedProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(env.flavor.displayName)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CareSync Foundation',
                        style: textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Architecture shell is ready. No features are built '
                        'yet.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _StatusRow(label: 'Flavor', value: env.flavor.name),
                      _StatusRow(
                        label: 'Logging',
                        value: env.enableLogging ? 'Enabled' : 'Disabled',
                      ),
                      _StatusRow(
                        label: 'Supabase',
                        value: supabaseReady ? 'Initialized' : 'Not configured',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: textTheme.labelLarge),
          Text(value, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
