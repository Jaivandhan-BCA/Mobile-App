import 'package:caresync/core/config/secure_storage_service.dart';
import 'package:caresync/core/error/app_exception.dart';
import 'package:caresync/core/error/failure.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:caresync/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:caresync/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/domain/entities/auth_user.dart';
import 'package:caresync/features/auth/domain/entities/authorization_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthDataSource extends Mock implements SupabaseAuthDataSource;

class _MockSecureStorage extends Mock implements SecureStorageService;

void main() {
  group('AppRole & AuthorizationPolicy', () {
    test('maps owner and admin strings to AppRole.admin', () {
      expect(AppRole.fromString('owner'), AppRole.admin);
      expect(AppRole.fromString('admin'), AppRole.admin);
      expect(AppRole.fromString('caregiver'), AppRole.caregiver);
      expect(AppRole.fromString('family_member'), AppRole.familyMember);
      expect(AppRole.fromString('viewer'), AppRole.viewer);
      expect(AppRole.fromString(null), AppRole.caregiver);
    });

    test('enforces role and verification authorization rules', () {
      const admin = AuthUser(
        id: '1',
        email: 'admin@caresync.app',
        fullName: 'Admin',
        role: AppRole.admin,
        emailVerified: true,
        accountStatus: AccountStatus.active,
      );
      const caregiver = AuthUser(
        id: '2',
        email: 'care@caresync.app',
        fullName: 'Caregiver',
        role: AppRole.caregiver,
        emailVerified: true,
        accountStatus: AccountStatus.active,
      );
      const viewer = AuthUser(
        id: '3',
        email: 'view@caresync.app',
        fullName: 'Viewer',
        role: AppRole.viewer,
        emailVerified: true,
        accountStatus: AccountStatus.active,
      );
      final unverifiedAdmin = admin.copyWith(emailVerified: false);

      expect(AuthorizationPolicy.canManageHousehold(admin), isTrue);
      expect(AuthorizationPolicy.canManageHousehold(caregiver), isFalse);
      expect(AuthorizationPolicy.canManageMedications(caregiver), isTrue);
      expect(AuthorizationPolicy.canCreateHandover(caregiver), isTrue);
      expect(AuthorizationPolicy.canViewAuditLogs(caregiver), isTrue);
      expect(AuthorizationPolicy.canWriteTasksOrObservations(viewer), isFalse);
      expect(AuthorizationPolicy.canAccessApp(unverifiedAdmin), isFalse);
      expect(AuthorizationPolicy.canManageHousehold(unverifiedAdmin), isFalse);
    });
  });

  group('SupabaseAuthRepository', () {
    late _MockAuthDataSource dataSource;
    late _MockSecureStorage secureStorage;
    late SupabaseAuthRepository repository;

    setUp(() {
      dataSource = _MockAuthDataSource();
      secureStorage = _MockSecureStorage();
      repository = SupabaseAuthRepository(
        dataSource: dataSource,
        secureStorage: secureStorage,
        logger: AppLogger(enabled: false),
      );
    });

    test('signUp returns EmailVerificationPending when unverified', () async {
      when(
        () => dataSource.signUp(
          email: 'new@caresync.app',
          password: 'Password123!',
          fullName: 'New User',
          role: AppRole.caregiver,
        ),
      ).thenAnswer(
        (_) async =>
            const AuthEmailVerificationPending(email: 'new@caresync.app'),
      );

      final result = await repository.signUp(
        email: 'new@caresync.app',
        password: 'Password123!',
        fullName: 'New User',
        role: AppRole.caregiver,
      );

      expect(result.isSuccess, isTrue);
      expect(
        result.dataOrNull,
        const AuthEmailVerificationPending(email: 'new@caresync.app'),
      );
    });

    test('signIn maps AuthException into AuthFailure', () async {
      when(
        () => dataSource.signIn(email: 'user@caresync.app', password: 'wrong'),
      ).thenThrow(const AuthException(message: 'Invalid login credentials'));

      final result = await repository.signIn(
        email: 'user@caresync.app',
        password: 'wrong',
      );

      expect(result.isFailure, isTrue);
      expect(
        result.failureOrNull,
        const AuthFailure(message: 'Invalid login credentials'),
      );
    });

    test(
      'signOut clears persisted Supabase session from secure storage',
      () async {
        when(() => dataSource.signOut()).thenAnswer((_) async {});
        when(() => secureStorage.delete('caresync_supabase_session'))
            .thenAnswer((_) async {});

        final result = await repository.signOut();

        expect(result.isSuccess, isTrue);
        verify(() => dataSource.signOut()).called(1);
        verify(() => secureStorage.delete('caresync_supabase_session'))
            .called(1);
      },
    );
  });
}
