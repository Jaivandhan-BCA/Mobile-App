import 'package:caresync/core/error/result.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_invitation.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_member.dart';

/// Domain contract for caregiver team management, invitations, recipient
/// assignments, and access removal.
abstract interface class CaregiverRepository {
  Future<Result<List<CaregiverMember>>> loadMembers({
    required String householdId,
  });

  Future<Result<List<CaregiverInvitation>>> loadInvitations({
    required String householdId,
  });

  Future<Result<CaregiverInvitation>> sendInvitation({
    required String householdId,
    required String email,
    required AppRole role,
    required List<String> recipientIds,
  });

  Future<Result<CaregiverMember>> acceptInvitation({required String rawToken});

  Future<Result<void>> revokeInvitation({
    required String householdId,
    required String invitationId,
  });

  Future<Result<void>> updateMemberRole({
    required String householdId,
    required String memberId,
    required AppRole newRole,
  });

  Future<Result<void>> updateRecipientAssignments({
    required String householdId,
    required String memberId,
    required List<String> recipientIds,
  });

  Future<Result<void>> removeMemberAccess({
    required String householdId,
    required String memberId,
  });
}
