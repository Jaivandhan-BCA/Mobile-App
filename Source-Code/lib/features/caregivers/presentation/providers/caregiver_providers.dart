import 'package:caresync/core/error/failure.dart';
import 'package:caresync/core/error/result.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:caresync/core/network/supabase_provider.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/domain/entities/auth_user.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:caresync/features/caregivers/data/datasources/supabase_caregiver_datasource.dart';
import 'package:caresync/features/caregivers/data/repositories/supabase_caregiver_repository.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_invitation.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_member.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_permissions.dart';
import 'package:caresync/features/caregivers/domain/repositories/caregiver_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final supabaseCaregiverDataSourceProvider =
    Provider<SupabaseCaregiverDataSource?>((ref) {
      final client = ref.watch(supabaseClientProvider);
      if (client == null) return null;
      return SupabaseCaregiverDataSource(client);
    });

final caregiverRepositoryProvider = Provider<CaregiverRepository>((ref) {
  return SupabaseCaregiverRepository(
    dataSource: ref.watch(supabaseCaregiverDataSourceProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

class CaregiverTeamState extends Equatable {
  const CaregiverTeamState({
    required this.members,
    required this.invitations,
    this.lastCreatedInviteLink,
    this.isSubmitting = false,
  });

  const CaregiverTeamState.empty()
    : members = const [],
      invitations = const [],
      lastCreatedInviteLink = null,
      isSubmitting = false;

  final List<CaregiverMember> members;
  final List<CaregiverInvitation> invitations;
  final String? lastCreatedInviteLink;
  final bool isSubmitting;

  CaregiverTeamState copyWith({
    List<CaregiverMember>? members,
    List<CaregiverInvitation>? invitations,
    String? lastCreatedInviteLink,
    bool clearInviteLink = false,
    bool? isSubmitting,
  }) {
    return CaregiverTeamState(
      members: members ?? this.members,
      invitations: invitations ?? this.invitations,
      lastCreatedInviteLink: clearInviteLink
          ? null
          : (lastCreatedInviteLink ?? this.lastCreatedInviteLink),
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }

  @override
  List<Object?> get props => [
    members,
    invitations,
    lastCreatedInviteLink,
    isSubmitting,
  ];
}

/// Manages caregiver team members, invitations, roles, and recipient
/// assignments with client-side permission validation.
class CaregiverTeamController extends AsyncNotifier<CaregiverTeamState> {
  CaregiverRepository get _repo => ref.read(caregiverRepositoryProvider);

  AuthUser? get _actor {
    final auth = ref.read(currentAuthStateProvider);
    return auth is AuthAuthenticated ? auth.user : null;
  }

  @override
  Future<CaregiverTeamState> build() async {
    final actor = _actor;
    final householdId = actor?.activeHouseholdId;
    if (actor == null || householdId == null || householdId.isEmpty) {
      return const CaregiverTeamState.empty();
    }
    return await _fetchTeam(householdId);
  }

  Future<CaregiverTeamState> _fetchTeam(String householdId) async {
    final membersRes = await _repo.loadMembers(householdId: householdId);
    final invitesRes = await _repo.loadInvitations(householdId: householdId);

    final members = membersRes.fold(
      onSuccess: (list) => list,
      onFailure: (failure) => throw StateError(failure.message),
    );
    final invitations = invitesRes.fold(
      onSuccess: (list) => list,
      onFailure: (_) => const <CaregiverInvitation>[],
    );

    return CaregiverTeamState(members: members, invitations: invitations);
  }

  Future<void> refresh() async {
    final householdId = _actor?.activeHouseholdId;
    if (householdId == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchTeam(householdId));
  }

  Future<Result<CaregiverInvitation>> sendInvitation({
    required String email,
    required AppRole role,
    required List<String> recipientIds,
  }) async {
    final actor = _actor;
    final householdId = actor?.activeHouseholdId;
    if (actor == null || householdId == null) {
      return const Err(AuthFailure(message: 'No active household selected.'));
    }
    if (!CaregiverPermissions.canInviteCaregivers(actor)) {
      return const Err(
        AuthFailure(message: 'Only household admins can send invitations.'),
      );
    }

    final result = await _repo.sendInvitation(
      householdId: householdId,
      email: email,
      role: role,
      recipientIds: recipientIds,
    );

    if (result case Success(:final value)) {
      final current = state.value ?? const CaregiverTeamState.empty();
      state = AsyncData(
        current.copyWith(
          invitations: [value, ...current.invitations],
          lastCreatedInviteLink: value.inviteLink,
        ),
      );
    }
    return result;
  }

  Future<Result<void>> revokeInvitation(String invitationId) async {
    final actor = _actor;
    final householdId = actor?.activeHouseholdId;
    if (actor == null || householdId == null) {
      return const Err(AuthFailure(message: 'No active household selected.'));
    }
    if (!CaregiverPermissions.canRevokeInvitation(actor)) {
      return const Err(
        AuthFailure(message: 'Only household admins can revoke invitations.'),
      );
    }

    final result = await _repo.revokeInvitation(
      householdId: householdId,
      invitationId: invitationId,
    );
    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }

  Future<Result<void>> updateMemberRole({
    required CaregiverMember target,
    required AppRole newRole,
  }) async {
    final actor = _actor;
    final householdId = actor?.activeHouseholdId;
    final members = state.value?.members ?? const [];
    if (actor == null || householdId == null) {
      return const Err(AuthFailure(message: 'No active household selected.'));
    }
    if (!CaregiverPermissions.canChangeRole(
      actor: actor,
      target: target,
      allMembers: members,
    )) {
      return const Err(
        ValidationFailure(
          message: 'Permission denied or cannot demote the last active admin.',
        ),
      );
    }

    final result = await _repo.updateMemberRole(
      householdId: householdId,
      memberId: target.id,
      newRole: newRole,
    );
    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }

  Future<Result<void>> updateRecipientAssignments({
    required CaregiverMember target,
    required List<String> recipientIds,
  }) async {
    final actor = _actor;
    final householdId = actor?.activeHouseholdId;
    if (actor == null || householdId == null) {
      return const Err(AuthFailure(message: 'No active household selected.'));
    }
    if (!CaregiverPermissions.canAssignRecipients(actor)) {
      return const Err(
        AuthFailure(message: 'Only household admins can assign recipients.'),
      );
    }

    final result = await _repo.updateRecipientAssignments(
      householdId: householdId,
      memberId: target.id,
      recipientIds: recipientIds,
    );
    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }

  Future<Result<void>> removeMemberAccess(CaregiverMember target) async {
    final actor = _actor;
    final householdId = actor?.activeHouseholdId;
    final members = state.value?.members ?? const [];
    if (actor == null || householdId == null) {
      return const Err(AuthFailure(message: 'No active household selected.'));
    }
    if (!CaregiverPermissions.canRemoveAccess(
      actor: actor,
      target: target,
      allMembers: members,
    )) {
      return const Err(
        ValidationFailure(
          message: 'Permission denied or cannot remove the last active admin.',
        ),
      );
    }

    final result = await _repo.removeMemberAccess(
      householdId: householdId,
      memberId: target.id,
    );
    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }
}

final caregiverTeamControllerProvider =
    AsyncNotifierProvider<CaregiverTeamController, CaregiverTeamState>(
      CaregiverTeamController.new,
    );
