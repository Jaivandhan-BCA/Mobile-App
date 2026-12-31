import 'package:caresync/core/error/result.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/domain/entities/auth_user.dart';

/// Domain contract for authentication, session lifecycle, verification, and
/// password recovery.
abstract interface class AuthRepository {
  /// Emits authentication state changes driven by Supabase auth events and
  /// account authorization checks.
  Stream<AuthState> watchAuthState();

  /// Resolves the current authenticated user and their authorization status.
  Future<Result<AuthState>> getCurrentAuthState();

  /// Registers a new CareSync account with email, password, full name, and
  /// requested [role] (`admin` or `caregiver`).
  Future<Result<AuthState>> signUp({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  });

  /// Signs in an existing user using email and password.
  Future<Result<AuthState>> signIn({
    required String email,
    required String password,
  });

  /// Signs out the current user and clears persisted secure session tokens.
  Future<Result<void>> signOut();

  /// Resends the email verification link to [email].
  Future<Result<void>> resendVerificationEmail({required String email});

  /// Sends a password reset email to [email].
  Future<Result<void>> sendPasswordResetEmail({required String email});

  /// Updates the signed-in user's password during password recovery or
  /// settings changes.
  Future<Result<AuthUser>> updatePassword({required String newPassword});

  /// Refreshes the current session to re-check email verification and account
  /// authorization status.
  Future<Result<AuthState>> refreshSession();
}
