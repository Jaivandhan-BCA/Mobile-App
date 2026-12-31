import 'package:caresync/app/router/app_routes.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:caresync/features/auth/data/services/app_lock_service.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:caresync/features/auth/presentation/widgets/role_guard.dart';
import 'package:caresync/features/shell/presentation/providers/shell_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class MoreTabScreen extends ConsumerWidget {
  const MoreTabScreen({super.key});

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
    final authState = ref.watch(currentAuthStateProvider);
    final lockState = ref.watch(appLockControllerProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (user != null)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: colorScheme.primaryContainer,
                child: Icon(
                  Icons.person,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              title: Text(user.fullName.isEmpty ? user.email : user.fullName),
              subtitle: Text('${user.email} • ${user.role.displayName}'),
            ),
          ),
        const SizedBox(height: 8),
        RoleGuard(
          allowedRoles: const {AppRole.admin},
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                avatar: const Icon(Icons.admin_panel_settings, size: 18),
                label: const Text('Admin Privileges Active'),
                backgroundColor: colorScheme.primaryContainer,
              ),
            ),
          ),
        ),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.group_outlined),
                title: const Text('Care Team & Invitations'),
                subtitle: const Text('Roles, assignments & invitations'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.caregiversPath),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Notifications'),
                subtitle: Text('$unreadCount unread'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.notificationsPath),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  lockState.isEnabled ? Icons.lock : Icons.lock_open,
                ),
                title: const Text('App Lock'),
                subtitle: Text(
                  lockState.isEnabled ? 'PIN protection enabled' : 'Disabled',
                ),
                trailing: lockState.isEnabled
                    ? TextButton(
                        onPressed: () => ref
                            .read(appLockControllerProvider.notifier)
                            .disable(),
                        child: const Text('Disable'),
                      )
                    : TextButton(
                        onPressed: () => _showEnablePinDialog(context, ref),
                        child: const Text('Enable'),
                      ),
              ),
              if (lockState.isEnabled) ...[
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.phonelink_lock_outlined),
                  title: const Text('Lock App Now'),
                  onTap: () => ref
                      .read(appLockControllerProvider.notifier)
                      .lockIfEnabled(),
                ),
              ],
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Environment'),
                subtitle: Text(env.flavor.displayName),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () =>
              ref.read(authActionControllerProvider.notifier).signOut(),
          icon: const Icon(Icons.logout),
          label: const Text('Sign Out'),
        ),
      ],
    );
  }
}
