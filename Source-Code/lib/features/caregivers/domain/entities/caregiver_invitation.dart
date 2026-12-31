import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:equatable/equatable.dart';

enum InvitationStatus {
  pending,
  accepted,
  revoked,
  expired;

  static InvitationStatus fromString(String? value) {
    return switch (value?.trim().toLowerCase()) {
      'accepted' => InvitationStatus.accepted,
      'revoked' => InvitationStatus.revoked,
      'expired' => InvitationStatus.expired,
      _ => InvitationStatus.pending,
    };
  }
}

/// Secure caregiver invitation record with optional one-time deep link.
class CaregiverInvitation extends Equatable {
  const CaregiverInvitation({
    required this.id,
    required this.householdId,
    required this.email,
    required this.role,
    required this.status,
    required this.assignedRecipientIds,
    required this.expiresAt,
    this.inviteLink,
  });

  final String id;
  final String householdId;
  final String email;
  final AppRole role;
  final InvitationStatus status;
  final List<String> assignedRecipientIds;
  final DateTime expiresAt;

  /// Populated only immediately after creation so an admin can share the
  /// one-time `io.caresync.app://invite?token=...` link.
  final String? inviteLink;

  bool get isExpired => DateTime.now().toUtc().isAfter(expiresAt);

  @override
  List<Object?> get props => [
    id,
    householdId,
    email,
    role,
    status,
    assignedRecipientIds,
    expiresAt,
    inviteLink,
  ];
}
