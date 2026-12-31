import 'package:caresync/features/shell/domain/entities/app_notification.dart';
import 'package:caresync/features/shell/domain/entities/care_recipient_summary.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Available care recipients for the active household.
final careRecipientsProvider = Provider<List<CareRecipientSummary>>((ref) {
  return const [
    CareRecipientSummary(
      id: 'recipient-1',
      fullName: 'Eleanor Vance',
      relationship: 'Mother',
      careNotes: 'Morning blood pressure & medication check',
    ),
    CareRecipientSummary(
      id: 'recipient-2',
      fullName: 'Arthur Vance',
      relationship: 'Father',
      careNotes: 'Mobility assistance & afternoon hydration',
    ),
  ];
});

/// Manages the currently selected care recipient in the application shell.
class SelectedRecipientController extends Notifier<CareRecipientSummary?> {
  @override
  CareRecipientSummary? build() {
    final recipients = ref.watch(careRecipientsProvider);
    return recipients.isEmpty ? null : recipients.first;
  }

  void selectRecipient(CareRecipientSummary? recipient) {
    if (recipient == null) return;
    state = recipient;
  }
}

final selectedRecipientProvider =
    NotifierProvider<SelectedRecipientController, CareRecipientSummary?>(
      SelectedRecipientController.new,
    );

/// Manages shell notifications and unread state.
class NotificationsController extends Notifier<List<AppNotification>> {
  @override
  List<AppNotification> build() {
    final now = DateTime.now();
    return [
      AppNotification(
        id: 'notif-1',
        title: 'Shift Handover Ready',
        body: 'Review morning care summary before the afternoon shift.',
        category: NotificationCategory.handover,
        createdAt: now.subtract(const Duration(minutes: 12)),
      ),
      AppNotification(
        id: 'notif-2',
        title: 'Upcoming Care Task',
        body: 'Afternoon hydration check is scheduled in 30 minutes.',
        category: NotificationCategory.task,
        createdAt: now.subtract(const Duration(minutes: 45)),
      ),
      AppNotification(
        id: 'notif-3',
        title: 'Security Active',
        body: 'Household isolation and encrypted session storage enabled.',
        category: NotificationCategory.system,
        createdAt: now.subtract(const Duration(hours: 3)),
        isRead: true,
      ),
    ];
  }

  void markAsRead(String id) {
    state = [
      for (final item in state)
        if (item.id == id) item.copyWith(isRead: true) else item,
    ];
  }

  void markAllAsRead() {
    state = [for (final item in state) item.copyWith(isRead: true)];
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsController, List<AppNotification>>(
      NotificationsController.new,
    );

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationsProvider);
  return notifications.where((n) => !n.isRead).length;
});
