import 'package:caresync/features/shell/domain/entities/app_notification.dart';
import 'package:caresync/features/shell/presentation/providers/shell_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  IconData _iconForCategory(NotificationCategory category) {
    return switch (category) {
      NotificationCategory.task => Icons.check_circle_outline,
      NotificationCategory.medication => Icons.medication_outlined,
      NotificationCategory.handover => Icons.swap_horiz,
      NotificationCategory.system => Icons.shield_outlined,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: () =>
                  ref.read(notificationsProvider.notifier).markAllAsRead(),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: notifications.isEmpty
          ? Center(
              child: Text(
                'No notifications yet.',
                style: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = notifications[index];
                return Card(
                  color: item.isRead
                      ? null
                      : colorScheme.secondaryContainer.withValues(alpha: 0.45),
                  child: ListTile(
                    leading: Icon(
                      _iconForCategory(item.category),
                      color: item.isRead
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.primary,
                    ),
                    title: Text(
                      item.title,
                      style: item.isRead
                          ? textTheme.titleSmall
                          : textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                    ),
                    subtitle: Text(item.body),
                    trailing: item.isRead
                        ? null
                        : Icon(
                            Icons.circle,
                            size: 10,
                            color: colorScheme.primary,
                          ),
                    onTap: () => ref
                        .read(notificationsProvider.notifier)
                        .markAsRead(item.id),
                  ),
                );
              },
            ),
    );
  }
}
