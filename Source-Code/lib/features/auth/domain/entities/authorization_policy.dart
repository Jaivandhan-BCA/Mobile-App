import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_user.dart';

/// Pure-Dart authorization policy for CareSync roles and account status.
abstract final class AuthorizationPolicy {
  static bool canAccessApp(AuthUser user) => user.isAuthorized;

  static bool canManageHousehold(AuthUser user) =>
      user.isAuthorized && user.role == AppRole.admin;

  static bool canManageMedications(AuthUser user) =>
      user.isAuthorized &&
      (user.role == AppRole.admin || user.role == AppRole.caregiver);

  static bool canCreateHandover(AuthUser user) =>
      user.isAuthorized &&
      (user.role == AppRole.admin || user.role == AppRole.caregiver);

  static bool canViewAuditLogs(AuthUser user) =>
      user.isAuthorized &&
      (user.role == AppRole.admin || user.role == AppRole.caregiver);

  static bool canWriteTasksOrObservations(AuthUser user) =>
      user.isAuthorized && user.role != AppRole.viewer;

  static bool hasAnyRole(AuthUser user, Set<AppRole> allowedRoles) =>
      user.isAuthorized && allowedRoles.contains(user.role);
}
