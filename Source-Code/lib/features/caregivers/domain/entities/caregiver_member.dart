import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:equatable/equatable.dart';

enum MemberStatus {
  active,
  invited,
  suspended,
  removed;

  static MemberStatus fromString(String? value) {
    return switch (value?.trim().toLowerCase()) {
      'invited' => MemberStatus.invited,
      'suspended' => MemberStatus.suspended,
      'removed' => MemberStatus.removed,
      _ => MemberStatus.active,
    };
  }
}

/// Household caregiver/admin membership with assigned care recipients.
class CaregiverMember extends Equatable {
  const CaregiverMember({
    required this.id,
    required this.householdId,
    required this.userId,
    required this.fullName,
    required this.email,
    required this.role,
    required this.status,
    required this.assignedRecipientIds,
    required this.joinedAt,
  });

  final String id;
  final String householdId;
  final String userId;
  final String fullName;
  final String email;
  final AppRole role;
  final MemberStatus status;
  final List<String> assignedRecipientIds;
  final DateTime joinedAt;

  CaregiverMember copyWith({
    AppRole? role,
    MemberStatus? status,
    List<String>? assignedRecipientIds,
  }) {
    return CaregiverMember(
      id: id,
      householdId: householdId,
      userId: userId,
      fullName: fullName,
      email: email,
      role: role ?? this.role,
      status: status ?? this.status,
      assignedRecipientIds: assignedRecipientIds ?? this.assignedRecipientIds,
      joinedAt: joinedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    householdId,
    userId,
    fullName,
    email,
    role,
    status,
    assignedRecipientIds,
    joinedAt,
  ];
}
