import 'package:caresync/core/error/app_exception.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/domain/entities/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Remote data source wrapping Supabase Auth and profile/membership lookups.
class SupabaseAuthDataSource {
  SupabaseAuthDataSource(this._client);

  final sb.SupabaseClient _client;

  static const String _redirectUrl = 'io.caresync.app://login-callback';

  Stream<sb.AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  sb.User? get currentUser => _client.auth.currentUser;

  Future<AuthState> resolveCurrentAuthState({
    bool isPasswordRecovery = false,
  }) async {
    final sbUser = _client.auth.currentUser;
    if (sbUser == null) {
      return const AuthUnauthenticated();
    }

    final authUser = await _buildAuthUser(sbUser);

    if (isPasswordRecovery) {
      return AuthPasswordRecovery(user: authUser);
    }

    if (!authUser.emailVerified) {
      return AuthEmailVerificationPending(email: authUser.email);
    }

    if (authUser.accountStatus == AccountStatus.suspended) {
      return AuthUnauthorized(
        user: authUser,
        reason: 'Your account has been suspended or removed.',
      );
    }

    return AuthAuthenticated(user: authUser);
  }

  Future<AuthState> signUp({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: _redirectUrl,
      data: <String, dynamic>{
        'full_name': fullName.trim(),
        'role': role.dbValue,
      },
    );

    final user = response.user;
    if (user == null) {
      throw const AuthException(
        message: 'Registration did not return a user account.',
      );
    }

    if (response.session == null || user.emailConfirmedAt == null) {
      return AuthEmailVerificationPending(email: user.email ?? email.trim());
    }

    return await resolveCurrentAuthState();
  }

  Future<AuthState> signIn({
    required String email,
    required String password,
  }) async {
    final state = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final user = state.user;
    if (user == null) {
      throw const AuthException(message: 'Invalid email or password.');
    }

    return await resolveCurrentAuthState();
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> resendVerificationEmail({required String email}) =>
      _client.auth.resend(
        type: sb.OtpType.signup,
        email: email.trim(),
        emailRedirectTo: _redirectUrl,
      );

  Future<void> sendPasswordResetEmail({required String email}) => _client.auth
      .resetPasswordForEmail(email.trim(), redirectTo: _redirectUrl);

  Future<AuthUser> updatePassword({required String newPassword}) async {
    final response = await _client.auth.updateUser(
      sb.UserAttributes(password: newPassword),
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException(message: 'Failed to update password.');
    }
    return await _buildAuthUser(user);
  }

  Future<AuthState> refreshSession() async {
    await _client.auth.refreshSession();
    return await resolveCurrentAuthState();
  }

  Future<AuthUser> _buildAuthUser(sb.User sbUser) async {
    final email = sbUser.email ?? '';
    final metadata = sbUser.userMetadata ?? <String, dynamic>{};
    var fullName = (metadata['full_name'] as String?) ?? '';
    var role = AppRole.fromString(metadata['role'] as String?);
    var accountStatus = AccountStatus.active;
    String? activeHouseholdId;

    final emailVerified = sbUser.emailConfirmedAt != null;

    try {
      final profileRow = await _client
          .from('profiles')
          .select('full_name, deleted_at')
          .eq('id', sbUser.id)
          .maybeSingle();

      if (profileRow != null) {
        final dbName = profileRow['full_name'] as String?;
        if (dbName != null && dbName.isNotEmpty) {
          fullName = dbName;
        }
        if (profileRow['deleted_at'] != null) {
          accountStatus = AccountStatus.suspended;
        }
      }

      final memberships = await _client
          .from('household_members')
          .select('household_id, role, status')
          .eq('user_id', sbUser.id);

      if (memberships.isNotEmpty) {
        final activeMemberships = memberships
            .where((row) => row['status'] == 'active')
            .toList(growable: false);

        if (activeMemberships.isNotEmpty) {
          final primary = activeMemberships.first;
          activeHouseholdId = primary['household_id'] as String?;
          role = AppRole.fromString(primary['role'] as String?);
        } else {
          accountStatus = AccountStatus.suspended;
        }
      }
    } on sb.PostgrestException {
      // Fallback to JWT metadata if profile/membership tables are not yet
      // populated (e.g. immediately after email confirmation).
    }

    if (!emailVerified && accountStatus == AccountStatus.active) {
      accountStatus = AccountStatus.pendingVerification;
    }

    return AuthUser(
      id: sbUser.id,
      email: email,
      fullName: fullName,
      role: role,
      emailVerified: emailVerified,
      accountStatus: accountStatus,
      activeHouseholdId: activeHouseholdId,
    );
  }
}
