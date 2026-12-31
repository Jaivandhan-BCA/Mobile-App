/// Application-level authorization roles mapped from Supabase
/// `household_role` (`owner` maps to [admin]).
enum AppRole {
  admin,
  caregiver,
  familyMember,
  viewer;

  /// Parses a role string from Supabase `household_members.role` or user
  /// metadata, defaulting to [AppRole.caregiver] when unspecified.
  static AppRole fromString(String? value) {
    return switch (value?.trim().toLowerCase()) {
      'admin' || 'owner' => AppRole.admin,
      'caregiver' => AppRole.caregiver,
      'family_member' || 'familymember' => AppRole.familyMember,
      'viewer' => AppRole.viewer,
      _ => AppRole.caregiver,
    };
  }

  /// Database enum value stored in Supabase `household_members.role`.
  String get dbValue => switch (this) {
    AppRole.admin => 'owner',
    AppRole.caregiver => 'caregiver',
    AppRole.familyMember => 'family_member',
    AppRole.viewer => 'viewer',
  };

  String get displayName => switch (this) {
    AppRole.admin => 'Admin',
    AppRole.caregiver => 'Caregiver',
    AppRole.familyMember => 'Family Member',
    AppRole.viewer => 'Viewer',
  };

  bool get isAdmin => this == AppRole.admin;
  bool get isCaregiver => this == AppRole.caregiver;
}

/// Account authorization state for the signed-in user.
enum AccountStatus { active, pendingVerification, suspended }
