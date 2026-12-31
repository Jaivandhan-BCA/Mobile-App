import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/presentation/widgets/role_guard.dart';
import 'package:caresync/features/shell/presentation/providers/shell_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class TasksTabScreen extends ConsumerWidget {
  const TasksTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipient = ref.watch(selectedRecipientProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text('Care Tasks', style: textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    recipient == null
                        ? 'Select a care recipient to manage tasks.'
                        : 'Tasks for ${recipient.fullName} will appear here.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  RoleGuard(
                    allowedRoles: const {
                      AppRole.admin,
                      AppRole.caregiver,
                      AppRole.familyMember,
                    },
                    child: FilledButton.tonalIcon(
                      onPressed: null,
                      icon: const Icon(Icons.add_task),
                      label: const Text('Task Module Coming Next'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
