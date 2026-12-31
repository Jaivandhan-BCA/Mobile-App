import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/domain/entities/authorization_policy.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Conditionally renders [child] when the authenticated user holds one of
/// [allowedRoles] and is authorized; otherwise renders [fallback].
class RoleGuard extends ConsumerWidget {
  const RoleGuard({
    required this.allowedRoles,
    required this.child,
    this.fallback = const SizedBox.shrink(),
    super.key,
  });

  final Set<AppRole> allowedRoles;
  final Widget child;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(currentAuthStateProvider);
    if (authState case AuthAuthenticated(:final user)) {
      if (AuthorizationPolicy.hasAnyRole(user, allowedRoles)) {
        return child;
      }
    }
    return fallback;
  }
}
