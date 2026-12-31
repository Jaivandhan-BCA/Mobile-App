import 'package:caresync/app/router/app_routes.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:caresync/features/shell/presentation/providers/shell_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeTabScreen extends ConsumerWidget {
  const HomeTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipient = ref.watch(selectedRecipientProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final authState = ref.watch(currentAuthStateProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;
    final greetingName = user == null
        ? null
        : (user.fullName.isEmpty ? user.email : user.fullName);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final cards = [
          _SummaryTile(
            icon: Icons.check_circle_outline,
            title: 'Care Tasks',
            subtitle: recipient == null
                ? 'Select a recipient to view tasks'
                : 'Daily schedule for ${recipient.fullName}',
            onTap: () => context.go(AppRoutes.tasksPath),
          ),
          _SummaryTile(
            icon: Icons.swap_horiz,
            title: 'Shift Handover',
            subtitle: 'Immutable care shift summaries',
            onTap: () => context.go(AppRoutes.handoverPath),
          ),
          _SummaryTile(
            icon: Icons.note_alt_outlined,
            title: 'Care Notes',
            subtitle: 'Observations and daily logs',
            onTap: () => context.go(AppRoutes.notesPath),
          ),
          _SummaryTile(
            icon: Icons.notifications_outlined,
            title: 'Notifications',
            subtitle: unreadCount == 0
                ? 'All caught up'
                : '$unreadCount unread alerts',
            onTap: () => context.push(AppRoutes.notificationsPath),
          ),
        ];

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greetingName == null
                          ? 'CareSync Overview'
                          : 'Hello, $greetingName',
                      style: textTheme.titleLarge?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      recipient == null
                          ? 'No care recipient selected.'
                          : 'Active recipient: ${recipient.fullName} '
                                '(${recipient.relationship})',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    if (recipient?.careNotes != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        recipient!.careNotes!,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (isWide)
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.5,
                children: cards,
              )
            else
              for (final card in cards) ...[card, const SizedBox(height: 8)],
          ],
        );
      },
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(icon, color: colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
