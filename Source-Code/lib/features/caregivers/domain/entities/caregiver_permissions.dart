import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_user.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_member.dart';

/// Pure-Dart permission validation rules for caregiver management.
abstract final class CaregiverPermissions {
  static bool canViewTeam(AuthUser actor) => actor.isAuthorized;

  static bool canInviteCaregivers(AuthUser actor) =>
      actor.isAuthorized && actor.role == AppRole.admin;

  static bool canRevokeInvitation(AuthUser actor) =>
      actor.isAuthorized && actor.role == AppRole.admin;

  static bool canAssignRecipients(AuthUser actor) =>
      actor.isAuthorized && actor.role == AppRole.admin;

  /// Admins can change other members' roles, or their own only if another
  /// active admin exists in [allMembers].
  static bool canChangeRole({
    required AuthUser actor,
    required CaregiverMember target,
    required List<CaregiverMember> allMembers,
  }) {
    if (!actor.isAuthorized || actor.role != AppRole.admin) return false;
    if (target.userId != actor.id) return true;
    return _activeAdminCount(allMembers) > 1;
  }

  /// Admins can remove members, except the last active admin in the household.
  static bool canRemoveAccess({
    required AuthUser actor,
    required CaregiverMember target,
    required List<CaregiverMember> allMembers,
  }) {
    if (!actor.isAuthorized || actor.role != AppRole.admin) return false;
    if (target.role == AppRole.admin &&
        target.status == MemberStatus.active &&
        _activeAdminCount(allMembers) <= 1) {
      return false;
    }
    return true;
  }

  /// Extracts a raw token from either a deep link
  /// (`io.caresync.app://invite?token=...`) or a raw pasted token string.
  static String? extractInvitationToken(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('token')) {
      final token = uri.queryParameters['token']?.trim();
      return (token == null || token.isEmpty) ? null : token;
    }
    return trimmed;
  }

  static int _activeAdminCount(List<CaregiverMember> members) {
    return members
        .where(
          (m) => m.role == AppRole.admin && m.status == MemberStatus.active,
        )
        .length;
  }
}
