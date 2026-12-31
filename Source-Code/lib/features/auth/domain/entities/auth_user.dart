import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:equatable/equatable.dart';

/// Authenticated CareSync user entity independent of Supabase SDK types.
class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.emailVerified,
    required this.accountStatus,
    this.activeHouseholdId,
  });

  final String id;
  final String email;
  final String fullName;
  final AppRole role;
  final bool emailVerified;
  final AccountStatus accountStatus;
  final String? activeHouseholdId;

  bool get isAuthorized =>
      emailVerified && accountStatus == AccountStatus.active;

  AuthUser copyWith({
    String? fullName,
    AppRole? role,
    bool? emailVerified,
    AccountStatus? accountStatus,
    String? activeHouseholdId,
  }) {
    return AuthUser(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      emailVerified: emailVerified ?? this.emailVerified,
      accountStatus: accountStatus ?? this.accountStatus,
      activeHouseholdId: activeHouseholdId ?? this.activeHouseholdId,
    );
  }

  @override
  List<Object?> get props => [
    id,
    email,
    fullName,
    role,
    emailVerified,
    accountStatus,
    activeHouseholdId,
  ];
}
