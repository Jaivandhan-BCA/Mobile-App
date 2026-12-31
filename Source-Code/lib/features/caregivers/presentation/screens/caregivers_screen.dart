import 'package:caresync/app/router/app_routes.dart';
import 'package:caresync/core/error/failure.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_invitation.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_member.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_permissions.dart';
import 'package:caresync/features/caregivers/presentation/providers/caregiver_providers.dart';
import 'package:caresync/features/shell/presentation/providers/shell_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class CaregiversScreen extends ConsumerWidget {
  const CaregiversScreen({super.key});

  Future<void> _showInviteDialog(BuildContext context, WidgetRef ref) async {
    final emailController = TextEditingController();
    final recipients = ref.read(careRecipientsProvider);
    final selectedRecipientIds = <String>{
      if (recipients.isNotEmpty) recipients.first.id,
    };
    var selectedRole = AppRole.caregiver;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Invite Caregiver'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<AppRole>(
                  segments: const [
                    ButtonSegment(
                      value: AppRole.caregiver,
                      label: Text('Caregiver'),
                    ),
                    ButtonSegment(value: AppRole.admin, label: Text('Admin')),
                  ],
                  selected: {selectedRole},
                  onSelectionChanged: (values) =>
                      setDialogState(() => selectedRole = values.first),
                ),
                const SizedBox(height: 12),
                Text(
                  'Assign Recipients',
                  style: Theme.of(dialogContext).textTheme.labelLarge,
                ),
                for (final r in recipients)
                  CheckboxListTile(
                    value: selectedRecipientIds.contains(r.id),
                    contentPadding: EdgeInsets.zero,
                    title: Text(r.fullName),
                    onChanged: (checked) => setDialogState(() {
                      if (checked ?? false) {
                        selectedRecipientIds.add(r.id);
                      } else {
                        selectedRecipientIds.remove(r.id);
                      }
                    }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Send Invite'),
            ),
          ],
        ),
      ),
    );

    final email = emailController.text.trim();
    emailController.dispose();
    if (submitted != true || email.isEmpty) return;

    final result = await ref
        .read(caregiverTeamControllerProvider.notifier)
        .sendInvitation(
          email: email,
          role: selectedRole,
          recipientIds: selectedRecipientIds.toList(growable: false),
        );

    if (!context.mounted) return;
    result.fold(
      onSuccess: (invite) async {
        final link = invite.inviteLink;
        if (link != null) {
          await Clipboard.setData(ClipboardData(text: link));
        }
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              link == null
                  ? 'Invitation created for ${invite.email}.'
                  : 'Invitation link copied to clipboard.',
            ),
          ),
        );
      },
      onFailure: (failure) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message))),
    );
  }

  Future<void> _showAssignRecipientsDialog(
    BuildContext context,
    WidgetRef ref,
    CaregiverMember member,
  ) async {
    final recipients = ref.read(careRecipientsProvider);
    final selected = member.assignedRecipientIds.toSet();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Assign Recipients • ${member.fullName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final r in recipients)
                CheckboxListTile(
                  value: selected.contains(r.id),
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.fullName),
                  onChanged: (checked) => setDialogState(() {
                    if (checked ?? false) {
                      selected.add(r.id);
                    } else {
                      selected.remove(r.id);
                    }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    await ref
        .read(caregiverTeamControllerProvider.notifier)
        .updateRecipientAssignments(
          target: member,
          recipientIds: selected.toList(growable: false),
        );
  }

  Future<void> _confirmRemoveAccess(
    BuildContext context,
    WidgetRef ref,
    CaregiverMember member,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Caregiver Access'),
        content: Text(
          'Revoke access for '
          '${member.fullName.isEmpty ? member.email : member.fullName}? '
          'Their recipient assignments will be removed immediately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove Access'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final result = await ref
        .read(caregiverTeamControllerProvider.notifier)
        .removeMemberAccess(member);
    if (!context.mounted) return;
    result.fold(
      onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caregiver access removed.')),
      ),
      onFailure: (failure) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message))),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(currentAuthStateProvider);
    final actor = authState is AuthAuthenticated ? authState.user : null;
    final teamAsync = ref.watch(caregiverTeamControllerProvider);
    final recipients = ref.watch(careRecipientsProvider);
    final recipientMap = {for (final r in recipients) r.id: r.fullName};
    final canInvite =
        actor != null && CaregiverPermissions.canInviteCaregivers(actor);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Care Team & Invitations'),
        actions: [
          IconButton(
            tooltip: 'Accept Invitation',
            onPressed: () => context.push(AppRoutes.acceptInvitationPath),
            icon: const Icon(Icons.mark_email_read_outlined),
          ),
        ],
      ),
      floatingActionButton: canInvite
          ? FloatingActionButton.extended(
              onPressed: () => _showInviteDialog(context, ref),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Invite Caregiver'),
            )
          : null,
      body: teamAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) {
          final message = error is Failure ? error.message : error.toString();
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref
                        .read(caregiverTeamControllerProvider.notifier)
                        .refresh(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (team) {
          final pendingInvites = team.invitations
              .where((i) => i.status == InvitationStatus.pending)
              .toList(growable: false);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Team Members (${team.members.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (team.members.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No household members found yet.'),
                  ),
                ),
              for (final member in team.members)
                _MemberCard(
                  member: member,
                  recipientMap: recipientMap,
                  canChangeRole:
                      actor != null &&
                      CaregiverPermissions.canChangeRole(
                        actor: actor,
                        target: member,
                        allMembers: team.members,
                      ),
                  canAssign:
                      actor != null &&
                      CaregiverPermissions.canAssignRecipients(actor),
                  canRemove:
                      actor != null &&
                      CaregiverPermissions.canRemoveAccess(
                        actor: actor,
                        target: member,
                        allMembers: team.members,
                      ),
                  onChangeRole: (newRole) => ref
                      .read(caregiverTeamControllerProvider.notifier)
                      .updateMemberRole(target: member, newRole: newRole),
                  onAssignRecipients: () =>
                      _showAssignRecipientsDialog(context, ref, member),
                  onRemoveAccess: () =>
                      _confirmRemoveAccess(context, ref, member),
                ),
              const SizedBox(height: 20),
              Text(
                'Pending Invitations (${pendingInvites.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (pendingInvites.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No pending invitations.'),
                  ),
                ),
              for (final invite in pendingInvites)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.mail_outline),
                    title: Text(invite.email),
                    subtitle: Text('Role: ${invite.role.displayName}'),
                    trailing:
                        actor != null &&
                            CaregiverPermissions.canRevokeInvitation(actor)
                        ? TextButton(
                            onPressed: () => ref
                                .read(caregiverTeamControllerProvider.notifier)
                                .revokeInvitation(invite.id),
                            child: const Text('Revoke'),
                          )
                        : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.recipientMap,
    required this.canChangeRole,
    required this.canAssign,
    required this.canRemove,
    required this.onChangeRole,
    required this.onAssignRecipients,
    required this.onRemoveAccess,
  });

  final CaregiverMember member;
  final Map<String, String> recipientMap;
  final bool canChangeRole;
  final bool canAssign;
  final bool canRemove;
  final ValueChanged<AppRole> onChangeRole;
  final VoidCallback onAssignRecipients;
  final VoidCallback onRemoveAccess;

  @override
  Widget build(BuildContext context) {
    final displayTitle = member.fullName.isEmpty
        ? member.email
        : member.fullName;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      if (member.email.isNotEmpty)
                        Text(
                          member.email,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                Chip(label: Text(member.role.displayName)),
                if (canChangeRole || canAssign || canRemove)
                  PopupMenuButton<String>(
                    onSelected: (action) {
                      switch (action) {
                        case 'make_admin':
                          onChangeRole(AppRole.admin);
                        case 'make_caregiver':
                          onChangeRole(AppRole.caregiver);
                        case 'assign':
                          onAssignRecipients();
                        case 'remove':
                          onRemoveAccess();
                      }
                    },
                    itemBuilder: (context) => [
                      if (canChangeRole && member.role != AppRole.admin)
                        const PopupMenuItem(
                          value: 'make_admin',
                          child: Text('Promote to Admin'),
                        ),
                      if (canChangeRole && member.role != AppRole.caregiver)
                        const PopupMenuItem(
                          value: 'make_caregiver',
                          child: Text('Set Role to Caregiver'),
                        ),
                      if (canAssign)
                        const PopupMenuItem(
                          value: 'assign',
                          child: Text('Assign Recipients'),
                        ),
                      if (canRemove)
                        const PopupMenuItem(
                          value: 'remove',
                          child: Text('Remove Access'),
                        ),
                    ],
                  ),
              ],
            ),
            if (member.assignedRecipientIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final id in member.assignedRecipientIds)
                    Chip(
                      label: Text(recipientMap[id] ?? id),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
