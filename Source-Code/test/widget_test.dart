import 'package:caresync/app/app.dart';
import 'package:caresync/core/config/app_flavor.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:caresync/core/network/supabase_provider.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/domain/entities/auth_user.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const env = EnvConfig(
    flavor: AppFlavor.staging,
    supabaseUrl: '',
    supabaseAnonKey: '',
    apiBaseUrl: '',
    enableLogging: true,
  );

  testWidgets('renders LoginScreen when unauthenticated', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(env),
          appLoggerProvider.overrideWithValue(AppLogger(enabled: false)),
          supabaseInitializedProvider.overrideWithValue(false),
          currentAuthStateProvider.overrideWithValue(
            const AuthUnauthenticated(),
          ),
        ],
        child: const CareSyncApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to CareSync'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('renders CareSync Workspace when authenticated as admin', (
    tester,
  ) async {
    const adminUser = AuthUser(
      id: 'user-1',
      email: 'admin@caresync.app',
      fullName: 'Dr. Jane',
      role: AppRole.admin,
      emailVerified: true,
      accountStatus: AccountStatus.active,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(env),
          appLoggerProvider.overrideWithValue(AppLogger(enabled: false)),
          supabaseInitializedProvider.overrideWithValue(false),
          currentAuthStateProvider.overrideWithValue(
            const AuthAuthenticated(user: adminUser),
          ),
        ],
        child: const CareSyncApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CareSync Staging'), findsOneWidget);
    expect(find.text('CareSync Workspace'), findsOneWidget);
    expect(find.text('Admin Privileges Active'), findsOneWidget);
  });
}
