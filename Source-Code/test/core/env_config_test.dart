import 'package:caresync/core/config/app_flavor.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppFlavor', () {
    test('parses supported values and defaults to dev', () {
      expect(AppFlavor.fromString('dev'), AppFlavor.dev);
      expect(AppFlavor.fromString('staging'), AppFlavor.staging);
      expect(AppFlavor.fromString('stage'), AppFlavor.staging);
      expect(AppFlavor.fromString('prod'), AppFlavor.prod);
      expect(AppFlavor.fromString('production'), AppFlavor.prod);
      expect(AppFlavor.fromString(''), AppFlavor.dev);
      expect(AppFlavor.fromString('unknown'), AppFlavor.dev);
    });

    test('exposes expected display names', () {
      expect(AppFlavor.dev.displayName, 'CareSync Dev');
      expect(AppFlavor.staging.displayName, 'CareSync Staging');
      expect(AppFlavor.prod.displayName, 'CareSync');
    });
  });

  group('EnvConfig', () {
    test('validate reports missing or insecure URLs', () {
      const config = EnvConfig(
        flavor: AppFlavor.prod,
        supabaseUrl: 'http://insecure.example.com',
        supabaseAnonKey: '',
        apiBaseUrl: 'ftp://invalid.example.com',
        enableLogging: false,
      );

      final issues = config.validate();
      expect(issues, hasLength(3));
      expect(config.hasSupabaseConfig, isFalse);
      expect(config.ensureValidForProd, throwsStateError);
    });

    test('validate passes when required HTTPS config is present', () {
      const config = EnvConfig(
        flavor: AppFlavor.prod,
        supabaseUrl: 'https://project.supabase.co',
        supabaseAnonKey: 'anon-key',
        apiBaseUrl: 'https://api.caresync.example.com',
        enableLogging: false,
      );

      expect(config.validate(), isEmpty);
      expect(config.hasSupabaseConfig, isTrue);
      expect(config.ensureValidForProd, returnsNormally);
    });

    test('non-prod flavors do not throw on ensureValidForProd', () {
      const config = EnvConfig(
        flavor: AppFlavor.dev,
        supabaseUrl: '',
        supabaseAnonKey: '',
        apiBaseUrl: '',
        enableLogging: true,
      );

      expect(config.ensureValidForProd, returnsNormally);
    });
  });
}
