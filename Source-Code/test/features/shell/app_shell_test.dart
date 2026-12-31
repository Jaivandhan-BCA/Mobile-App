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
import 'package:material_ui/material_ui.dart';

void main() {
  const env = EnvConfig(
    flavor: AppFlavor.dev,
    supabaseUrl: '',
    supabaseAnonKey: '',
    apiBaseUrl: '',
    enableLogging: false,
  );

  const adminUser = AuthUser(
    id: 'user-1',
    email: 'admin@caresync.app',
    fullName: 'Dr. Jane',
    role: AppRole.admin,
    emailVerified: true,
    accountStatus: AccountStatus.active,
  );

  Widget buildAuthenticatedApp() {
    return ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(env),
        appLoggerProvider.overrideWithValue(AppLogger(enabled: false)),
        supabaseInitializedProvider.overrideWithValue(false),
        currentAuthStateProvider.overrideWithValue(
          const AuthAuthenticated(user: adminUser),
        ),
      ],
      child: const CareSyncApp(),
    );
  }

  testWidgets('switches across all 5 bottom navigation tabs on mobile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildAuthenticatedApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(find.text('Tasks').last);
    await tester.pumpAndSettle();
    expect(find.text('Task Module Coming Next'), findsOneWidget);

    await tester.tap(find.text('Handover').last);
    await tester.pumpAndSettle();
    expect(find.text('Handover Snapshots Ready'), findsOneWidget);

    await tester.tap(find.text('Notes').last);
    await tester.pumpAndSettle();
    expect(find.text('Care Notes & Observations'), findsOneWidget);

    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();
    expect(find.text('Admin Privileges Active'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);
  });

  testWidgets('renders NavigationRail on tablet width >= 600px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildAuthenticatedApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('updates active recipient and marks notifications read', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildAuthenticatedApp());
    await tester.pumpAndSettle();

    // Switch care recipient from Eleanor Vance to Arthur Vance.
    await tester.tap(find.text('Eleanor Vance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arthur Vance'));
    await tester.pumpAndSettle();

    expect(find.text('Arthur Vance'), findsOneWidget);
    expect(
      find.text('Active recipient: Arthur Vance (Father)'),
      findsOneWidget,
    );

    // Open Notifications and mark all read.
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Shift Handover Ready'), findsOneWidget);

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.text('Mark all read'), findsNothing);
  });
}
