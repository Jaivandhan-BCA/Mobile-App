import 'package:caresync/features/shell/domain/entities/care_recipient_summary.dart';
import 'package:caresync/features/shell/presentation/providers/shell_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// AppBar action pill displaying the active care recipient and opening the
/// recipient switcher sheet.
class RecipientSelectorButton extends ConsumerWidget {
  const RecipientSelectorButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedRecipientProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => showRecipientSelectorSheet(context, ref),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              child: Text(
                selected?.initials ?? '?',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Text(
                selected?.fullName ?? 'Select Recipient',
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down,
              size: 18,
              color: colorScheme.onSecondaryContainer,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showRecipientSelectorSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return _RecipientSelectorSheet(
        onSelected: (recipient) {
          ref
              .read(selectedRecipientProvider.notifier)
              .selectRecipient(recipient);
          Navigator.of(sheetContext).pop();
        },
      );
    },
  );
}

class _RecipientSelectorSheet extends ConsumerWidget {
  const _RecipientSelectorSheet({required this.onSelected});

  final ValueChanged<CareRecipientSummary> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipients = ref.watch(careRecipientsProvider);
    final selected = ref.watch(selectedRecipientProvider);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                'Select Care Recipient',
                style: textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 8),
            for (final recipient in recipients)
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: CircleAvatar(
                  backgroundColor: recipient.id == selected?.id
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest,
                  foregroundColor: recipient.id == selected?.id
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                  child: Text(recipient.initials),
                ),
                title: Text(recipient.fullName),
                subtitle: Text(recipient.relationship),
                trailing: recipient.id == selected?.id
                    ? Icon(Icons.check_circle, color: colorScheme.primary)
                    : null,
                onTap: () => onSelected(recipient),
              ),
          ],
        ),
      ),
    );
  }
}
