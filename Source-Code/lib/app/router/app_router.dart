import 'package:caresync/app/router/app_routes.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:caresync/core/network/supabase_provider.dart';
import 'package:caresync/features/auth/data/services/app_lock_service.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:caresync/features/auth/presentation/screens/app_lock_screen.dart';
import 'package:caresync/features/auth/presentation/screens/email_verification_screen.dart';
import 'package:caresync/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:caresync/features/auth/presentation/screens/login_screen.dart';
import 'package:caresync/features/auth/presentation/screens/register_screen.dart';
import 'package:caresync/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:caresync/features/auth/presentation/screens/unauthorized_screen.dart';
import 'package:caresync/features/auth/presentation/widgets/role_guard.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Application [GoRouter] with reactive authentication, email verification,
/// password recovery, authorization, and App Lock route guards.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref
    ..onDispose(refreshNotifier.dispose)
    ..listen<AuthState>(
      currentAuthStateProvider,
      (_, _) => refreshNotifier.refresh(),
    )
    ..listen<AppLockState>(
      appLockControllerProvider,
      (_, _) => refreshNotifier.refresh(),
    );

  return GoRouter(
    initialLocation: AppRoutes.homePath,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(currentAuthStateProvider);
      final lockState = ref.read(appLockControllerProvider);
      final location = state.matchedLocation;

      const publicAuthPaths = {
        AppRoutes.loginPath,
        AppRoutes.registerPath,
        AppRoutes.forgotPasswordPath,
      };

      switch (authState) {
        case AuthLoading():
          return null;
        case AuthUnauthenticated():
          return publicAuthPaths.contains(location)
              ? null
              : AppRoutes.loginPath;
        case AuthEmailVerificationPending():
          return location == AppRoutes.verifyEmailPath
              ? null
              : AppRoutes.verifyEmailPath;
        case AuthPasswordRecovery():
          return location == AppRoutes.resetPasswordPath
              ? null
              : AppRoutes.resetPasswordPath;
        case AuthUnauthorized():
          return location == AppRoutes.unauthorizedPath
              ? null
              : AppRoutes.unauthorizedPath;
        case AuthAuthenticated():
          if (lockState.isLocked) {
            return location == AppRoutes.lockPath ? null : AppRoutes.lockPath;
          }
          if (publicAuthPaths.contains(location) ||
              location == AppRoutes.verifyEmailPath ||
              location == AppRoutes.resetPasswordPath ||
              location == AppRoutes.lockPath ||
              location == AppRoutes.unauthorizedPath) {
            return AppRoutes.homePath;
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: AppRoutes.homePath,
        name: AppRoutes.homeName,
        builder: (context, state) => const _AuthenticatedShellPage(),
      ),
      GoRoute(
        path: AppRoutes.loginPath,
        name: AppRoutes.loginName,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.registerPath,
        name: AppRoutes.registerName,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmailPath,
        name: AppRoutes.verifyEmailName,
        builder: (context, state) {
          final authState = ref.read(currentAuthStateProvider);
          final email = authState is AuthEmailVerificationPending
              ? authState.email
              : '';
          return EmailVerificationScreen(email: email);
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordPath,
        name: AppRoutes.forgotPasswordName,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPasswordPath,
        name: AppRoutes.resetPasswordName,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.lockPath,
        name: AppRoutes.lockName,
        builder: (context, state) => const AppLockScreen(),
      ),
      GoRoute(
        path: AppRoutes.unauthorizedPath,
        name: AppRoutes.unauthorizedName,
        builder: (context, state) {
          final authState = ref.read(currentAuthStateProvider);
          final reason = authState is AuthUnauthorized
              ? authState.reason
              : 'You do not have permission to access this workspace.';
          return UnauthorizedScreen(reason: reason);
        },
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

class _AuthenticatedShellPage extends ConsumerWidget {
  const _AuthenticatedShellPage();

  Future<void> _showEnablePinDialog(BuildContext context, WidgetRef ref) async {
    final pinController = TextEditingController();
    var enableBiometrics = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Enable App Lock'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pinController,
                obscureText: true,
                maxLength: 6,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '4–6 Digit PIN',
                  border: OutlineInputBorder(),
                ),
              ),
              CheckboxListTile(
                value: enableBiometrics,
                contentPadding: EdgeInsets.zero,
                title: const Text('Allow biometrics'),
                onChanged: (value) =>
                    setDialogState(() => enableBiometrics = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Save PIN'),
            ),
          ],
        ),
      ),
    );

    final pin = pinController.text.trim();
    pinController.dispose();

    if (confirmed != true || !AppLockService.isValidPinFormat(pin)) return;
    await ref
        .read(appLockControllerProvider.notifier)
        .enablePin(pin: pin, enableBiometrics: enableBiometrics);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envConfigProvider);
    final supabaseReady = ref.watch(supabaseInitializedProvider);
    final authState = ref.watch(currentAuthStateProvider);
    final lockState = ref.watch(appLockControllerProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(env.flavor.displayName),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () =>
                ref.read(authActionControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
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
                        'CareSync Workspace',
                        style: textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Authenticated session & role authorization active.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _StatusRow(label: 'Flavor', value: env.flavor.name),
                      _StatusRow(
                        label: 'Supabase',
                        value: supabaseReady ? 'Initialized' : 'Not configured',
                      ),
                      if (user != null) ...[
                        _StatusRow(label: 'User', value: user.email),
                        _StatusRow(label: 'Role', value: user.role.displayName),
                      ],
                      const SizedBox(height: 12),
                      RoleGuard(
                        allowedRoles: const {AppRole.admin},
                        child: Chip(
                          avatar: const Icon(
                            Icons.admin_panel_settings,
                            size: 18,
                          ),
                          label: const Text('Admin Privileges Active'),
                          backgroundColor: colorScheme.primaryContainer,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: lockState.isEnabled
                                ? OutlinedButton.icon(
                                    onPressed: () => ref
                                        .read(
                                          appLockControllerProvider.notifier,
                                        )
                                        .disable(),
                                    icon: const Icon(Icons.lock_open),
                                    label: const Text('Disable App Lock'),
                                  )
                                : FilledButton.tonalIcon(
                                    onPressed: () =>
                                        _showEnablePinDialog(context, ref),
                                    icon: const Icon(Icons.lock_outline),
                                    label: const Text('Enable App Lock'),
                                  ),
                          ),
                          if (lockState.isEnabled) ...[
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              tooltip: 'Lock Now',
                              onPressed: () => ref
                                  .read(appLockControllerProvider.notifier)
                                  .lockIfEnabled(),
                              icon: const Icon(Icons.lock),
                            ),
                          ],
                        ],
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
