import 'package:caresync/features/auth/domain/entities/auth_user.dart';
import 'package:equatable/equatable.dart';

/// High-level authentication state consumed by GoRouter and presentation
/// widgets.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

final class AuthEmailVerificationPending extends AuthState {
  const AuthEmailVerificationPending({required this.email});

  final String email;

  @override
  List<Object?> get props => [email];
}

final class AuthPasswordRecovery extends AuthState {
  const AuthPasswordRecovery({required this.user});

  final AuthUser user;

  @override
  List<Object?> get props => [user];
}

final class AuthUnauthorized extends AuthState {
  const AuthUnauthorized({required this.user, required this.reason});

  final AuthUser user;
  final String reason;

  @override
  List<Object?> get props => [user, reason];
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({required this.user});

  final AuthUser user;

  @override
  List<Object?> get props => [user];
}
