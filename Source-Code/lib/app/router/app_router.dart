import 'package:caresync/app/router/app_routes.dart';
import 'package:caresync/features/auth/data/services/app_lock_service.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:caresync/features/auth/presentation/screens/app_lock_screen.dart';
import 'package:caresync/features/auth/presentation/screens/email_verification_screen.dart';
import 'package:caresync/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:caresync/features/auth/presentation/screens/login_screen.dart';
import 'package:caresync/features/auth/presentation/screens/register_screen.dart';
import 'package:caresync/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:caresync/features/auth/presentation/screens/unauthorized_screen.dart';
import 'package:caresync/features/caregivers/presentation/screens/accept_invitation_screen.dart';
import 'package:caresync/features/caregivers/presentation/screens/caregivers_screen.dart';
import 'package:caresync/features/shell/presentation/screens/handover_tab_screen.dart';
import 'package:caresync/features/shell/presentation/screens/home_tab_screen.dart';
import 'package:caresync/features/shell/presentation/screens/more_tab_screen.dart';
import 'package:caresync/features/shell/presentation/screens/notes_tab_screen.dart';
import 'package:caresync/features/shell/presentation/screens/notifications_screen.dart';
import 'package:caresync/features/shell/presentation/screens/tasks_tab_screen.dart';
import 'package:caresync/features/shell/presentation/widgets/responsive_scaffold_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Application [GoRouter] with reactive authentication, App Lock, and the
/// 5-tab [StatefulShellRoute] application shell.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref
    ..onDispose(refreshNotifier.dispose)
    ..listen<AuthState>(
      currentAuthStateProvider,
      (_, _) => refreshNotifier.refresh(),
    )
    ..listen<AppLockState>(
      appLockControllerProvider,
      (_, _) => refreshNotifier.refresh(),
    );

  return GoRouter(
    initialLocation: AppRoutes.homePath,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(currentAuthStateProvider);
      final lockState = ref.read(appLockControllerProvider);
      final location = state.matchedLocation;

      const publicAuthPaths = {
        AppRoutes.loginPath,
        AppRoutes.registerPath,
        AppRoutes.forgotPasswordPath,
      };

      switch (authState) {
        case AuthLoading():
          return null;
        case AuthUnauthenticated():
          return publicAuthPaths.contains(location)
              ? null
              : AppRoutes.loginPath;
        case AuthEmailVerificationPending():
          return location == AppRoutes.verifyEmailPath
              ? null
              : AppRoutes.verifyEmailPath;
        case AuthPasswordRecovery():
          return location == AppRoutes.resetPasswordPath
              ? null
              : AppRoutes.resetPasswordPath;
        case AuthUnauthorized():
          return location == AppRoutes.unauthorizedPath
              ? null
              : AppRoutes.unauthorizedPath;
        case AuthAuthenticated():
          if (lockState.isLocked) {
            return location == AppRoutes.lockPath ? null : AppRoutes.lockPath;
          }
          if (publicAuthPaths.contains(location) ||
              location == AppRoutes.verifyEmailPath ||
              location == AppRoutes.resetPasswordPath ||
              location == AppRoutes.lockPath ||
              location == AppRoutes.unauthorizedPath ||
              location == '/') {
            return AppRoutes.homePath;
          }
          return null;
      }
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ResponsiveScaffoldShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.homePath,
                name: AppRoutes.homeName,
                builder: (context, state) => const HomeTabScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tasksPath,
                name: AppRoutes.tasksName,
                builder: (context, state) => const TasksTabScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.handoverPath,
                name: AppRoutes.handoverName,
                builder: (context, state) => const HandoverTabScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.notesPath,
                name: AppRoutes.notesName,
                builder: (context, state) => const NotesTabScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.morePath,
                name: AppRoutes.moreName,
                builder: (context, state) => const MoreTabScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.notificationsPath,
        name: AppRoutes.notificationsName,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.caregiversPath,
        name: AppRoutes.caregiversName,
        builder: (context, state) => const CaregiversScreen(),
      ),
      GoRoute(
        path: AppRoutes.acceptInvitationPath,
        name: AppRoutes.acceptInvitationName,
        builder: (context, state) => AcceptInvitationScreen(
          initialToken: state.uri.queryParameters['token'],
        ),
      ),
      GoRoute(
        path: AppRoutes.loginPath,
        name: AppRoutes.loginName,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.registerPath,
        name: AppRoutes.registerName,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmailPath,
        name: AppRoutes.verifyEmailName,
        builder: (context, state) {
          final authState = ref.read(currentAuthStateProvider);
          final email = authState is AuthEmailVerificationPending
              ? authState.email
              : '';
          return EmailVerificationScreen(email: email);
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordPath,
        name: AppRoutes.forgotPasswordName,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPasswordPath,
        name: AppRoutes.resetPasswordName,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.lockPath,
        name: AppRoutes.lockName,
        builder: (context, state) => const AppLockScreen(),
      ),
      GoRoute(
        path: AppRoutes.unauthorizedPath,
        name: AppRoutes.unauthorizedName,
        builder: (context, state) {
          final authState = ref.read(currentAuthStateProvider);
          final reason = authState is AuthUnauthorized
              ? authState.reason
              : 'You do not have permission to access this workspace.';
          return UnauthorizedScreen(reason: reason);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No route matched "${state.uri}".',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
});
