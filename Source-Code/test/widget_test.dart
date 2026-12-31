import 'package:caresync/app/app.dart';
import 'package:caresync/core/config/app_flavor.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:caresync/core/network/supabase_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders CareSync foundation shell with active flavor', (
    tester,
  ) async {
    const env = EnvConfig(
      flavor: AppFlavor.staging,
      supabaseUrl: '',
      supabaseAnonKey: '',
      apiBaseUrl: '',
      enableLogging: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(env),
          appLoggerProvider.overrideWithValue(AppLogger(enabled: false)),
          supabaseInitializedProvider.overrideWithValue(false),
        ],
        child: const CareSyncApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CareSync Staging'), findsOneWidget);
    expect(find.text('CareSync Foundation'), findsOneWidget);
    expect(find.text('staging'), findsOneWidget);
    expect(find.text('Not configured'), findsOneWidget);
  });
}
