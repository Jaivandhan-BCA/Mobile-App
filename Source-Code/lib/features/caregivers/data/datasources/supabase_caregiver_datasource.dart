import 'package:caresync/core/error/app_exception.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_invitation.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_member.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Remote Supabase data source for caregiver memberships, invitations,
/// recipient assignments, and access revocation.
class SupabaseCaregiverDataSource {
  SupabaseCaregiverDataSource(this._client);

  final sb.SupabaseClient _client;

  static const String _inviteBaseUri = 'io.caresync.app://invite';

  Future<List<CaregiverMember>> loadMembers({
    required String householdId,
  }) async {
    final rows = await _client
        .from('household_members')
        .select(
          'id, household_id, user_id, role, status, joined_at, '
          'profiles(full_name, email), '
          'recipient_assignments(care_recipient_id)',
        )
        .eq('household_id', householdId)
        .neq('status', 'removed')
        .order('joined_at');

    return rows.map(_mapMemberRow).toList(growable: false);
  }

  Future<List<CaregiverInvitation>> loadInvitations({
    required String householdId,
  }) async {
    final rows = await _client
        .from('household_invitations')
        .select(
          'id, household_id, email, role, status, '
          'assigned_recipient_ids, expires_at',
        )
        .eq('household_id', householdId)
        .order('created_at', ascending: false);

    return rows.map(_mapInvitationRow).toList(growable: false);
  }

  Future<CaregiverInvitation> sendInvitation({
    required String householdId,
    required String email,
    required AppRole role,
    required List<String> recipientIds,
  }) async {
    final result = await _client.rpc<List<dynamic>>(
      'create_household_invitation',
      params: <String, dynamic>{
        'p_household_id': householdId,
        'p_email': email.trim().toLowerCase(),
        'p_role': role.dbValue,
        'p_recipient_ids': recipientIds,
      },
    );

    if (result.isEmpty) {
      throw const ServerException(
        message: 'Invitation RPC returned no result.',
      );
    }

    final first = Map<String, dynamic>.from(result.first as Map);
    final rawToken = first['raw_token'] as String;
    final inviteUri = Uri.parse(_inviteBaseUri)
        .replace(queryParameters: <String, String>{'token': rawToken});

    return CaregiverInvitation(
      id: first['invitation_id'] as String,
      householdId: householdId,
      email: email.trim().toLowerCase(),
      role: role,
      status: InvitationStatus.pending,
      assignedRecipientIds: recipientIds,
      expiresAt: DateTime.parse(first['expires_at'] as String),
      inviteLink: inviteUri.toString(),
    );
  }

  Future<CaregiverMember> acceptInvitation({required String rawToken}) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'accept_household_invitation',
      params: <String, dynamic>{'p_raw_token': rawToken.trim()},
    );

    return CaregiverMember(
      id: row['id'] as String,
      householdId: row['household_id'] as String,
      userId: row['user_id'] as String,
      fullName: '',
      email: '',
      role: AppRole.fromString(row['role'] as String?),
      status: MemberStatus.fromString(row['status'] as String?),
      assignedRecipientIds: const [],
      joinedAt: DateTime.parse(row['joined_at'] as String),
    );
  }

  Future<void> revokeInvitation({
    required String householdId,
    required String invitationId,
  }) async {
    await _client
        .from('household_invitations')
        .update(<String, dynamic>{'status': 'revoked'})
        .eq('id', invitationId)
        .eq('household_id', householdId);
  }

  Future<void> updateMemberRole({
    required String householdId,
    required String memberId,
    required AppRole newRole,
  }) async {
    await _client
        .from('household_members')
        .update(<String, dynamic>{'role': newRole.dbValue})
        .eq('id', memberId)
        .eq('household_id', householdId);
  }

  Future<void> updateRecipientAssignments({
    required String householdId,
    required String memberId,
    required List<String> recipientIds,
  }) async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      throw const AuthException(message: 'Authentication required.');
    }

    await _client
        .from('recipient_assignments')
        .delete()
        .eq('household_id', householdId)
        .eq('member_id', memberId);

    if (recipientIds.isEmpty) return;

    final rows = recipientIds
        .map(
          (recipientId) => <String, dynamic>{
            'household_id': householdId,
            'care_recipient_id': recipientId,
            'member_id': memberId,
            'assigned_by': currentUserId,
          },
        )
        .toList(growable: false);

    await _client.from('recipient_assignments').insert(rows);
  }

  Future<void> removeMemberAccess({
    required String householdId,
    required String memberId,
  }) async {
    await _client.rpc<void>(
      'revoke_caregiver_access',
      params: <String, dynamic>{
        'p_household_id': householdId,
        'p_member_id': memberId,
      },
    );
  }

  CaregiverMember _mapMemberRow(Map<String, dynamic> row) {
    final profile = row['profiles'] as Map<String, dynamic>?;
    final assignments =
        row['recipient_assignments'] as List<dynamic>? ?? const [];

    final recipientIds = assignments
        .whereType<Map<String, dynamic>>()
        .map((a) => a['care_recipient_id'] as String)
        .toList(growable: false);

    return CaregiverMember(
      id: row['id'] as String,
      householdId: row['household_id'] as String,
      userId: row['user_id'] as String,
      fullName: (profile?['full_name'] as String?) ?? '',
      email: (profile?['email'] as String?) ?? '',
      role: AppRole.fromString(row['role'] as String?),
      status: MemberStatus.fromString(row['status'] as String?),
      assignedRecipientIds: recipientIds,
      joinedAt: DateTime.parse(row['joined_at'] as String),
    );
  }

  CaregiverInvitation _mapInvitationRow(Map<String, dynamic> row) {
    final rawRecipients =
        row['assigned_recipient_ids'] as List<dynamic>? ?? const [];

    return CaregiverInvitation(
      id: row['id'] as String,
      householdId: row['household_id'] as String,
      email: row['email'] as String,
      role: AppRole.fromString(row['role'] as String?),
      status: InvitationStatus.fromString(row['status'] as String?),
      assignedRecipientIds: rawRecipients
          .map((e) => e.toString())
          .toList(growable: false),
      expiresAt: DateTime.parse(row['expires_at'] as String),
    );
  }
}
