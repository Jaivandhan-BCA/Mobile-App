import 'package:caresync/core/config/app_flavor.dart';
import 'package:caresync/core/config/env_config.dart';
import 'package:caresync/core/error/result.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:caresync/core/network/supabase_provider.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/auth/domain/entities/auth_state.dart';
import 'package:caresync/features/auth/domain/entities/auth_user.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_invitation.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_member.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_permissions.dart';
import 'package:caresync/features/caregivers/domain/repositories/caregiver_repository.dart';
import 'package:caresync/features/caregivers/presentation/providers/caregiver_providers.dart';
import 'package:caresync/features/caregivers/presentation/screens/accept_invitation_screen.dart';
import 'package:caresync/features/caregivers/presentation/screens/caregivers_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCaregiverRepository extends Mock implements CaregiverRepository;

void main() {
  const adminUser = AuthUser(
    id: 'user-admin',
    email: 'admin@caresync.app',
    fullName: 'Dr. Jane',
    role: AppRole.admin,
    emailVerified: true,
    accountStatus: AccountStatus.active,
    activeHouseholdId: 'household-1',
  );

  const caregiverUser = AuthUser(
    id: 'user-caregiver',
    email: 'nurse@caresync.app',
    fullName: 'Alex Nurse',
    role: AppRole.caregiver,
    emailVerified: true,
    accountStatus: AccountStatus.active,
    activeHouseholdId: 'household-1',
  );

  final adminMember = CaregiverMember(
    id: 'member-1',
    householdId: 'household-1',
    userId: 'user-admin',
    fullName: 'Dr. Jane',
    email: 'admin@caresync.app',
    role: AppRole.admin,
    status: MemberStatus.active,
    assignedRecipientIds: const ['recipient-1'],
    joinedAt: DateTime(2026),
  );

  final caregiverMember = CaregiverMember(
    id: 'member-2',
    householdId: 'household-1',
    userId: 'user-caregiver',
    fullName: 'Alex Nurse',
    email: 'nurse@caresync.app',
    role: AppRole.caregiver,
    status: MemberStatus.active,
    assignedRecipientIds: const ['recipient-1'],
    joinedAt: DateTime(2026),
  );

  group('CaregiverPermissions', () {
    test('allows only admins to invite, assign, and remove access', () {
      final members = [adminMember, caregiverMember];

      expect(CaregiverPermissions.canInviteCaregivers(adminUser), isTrue);
      expect(CaregiverPermissions.canInviteCaregivers(caregiverUser), isFalse);
      expect(CaregiverPermissions.canAssignRecipients(adminUser), isTrue);
      expect(CaregiverPermissions.canAssignRecipients(caregiverUser), isFalse);
      expect(
        CaregiverPermissions.canRemoveAccess(
          actor: adminUser,
          target: caregiverMember,
          allMembers: members,
        ),
        isTrue,
      );
      expect(
        CaregiverPermissions.canRemoveAccess(
          actor: caregiverUser,
          target: caregiverMember,
          allMembers: members,
        ),
        isFalse,
      );
    });

    test('prevents removing or demoting the last active admin', () {
      final members = [adminMember, caregiverMember];

      expect(
        CaregiverPermissions.canRemoveAccess(
          actor: adminUser,
          target: adminMember,
          allMembers: members,
        ),
        isFalse,
      );
      expect(
        CaregiverPermissions.canChangeRole(
          actor: adminUser,
          target: adminMember,
          allMembers: members,
        ),
        isFalse,
      );
    });

    test('extracts token from deep link or raw token string', () {
      expect(
        CaregiverPermissions.extractInvitationToken(
          'io.caresync.app://invite?token=abc123XYZ',
        ),
        'abc123XYZ',
      );
      expect(
        CaregiverPermissions.extractInvitationToken('  raw-token-99  '),
        'raw-token-99',
      );
      expect(CaregiverPermissions.extractInvitationToken('   '), isNull);
    });
  });

  group('CaregiversScreen & AcceptInvitationScreen', () {
    const env = EnvConfig(
      flavor: AppFlavor.dev,
      supabaseUrl: '',
      supabaseAnonKey: '',
      apiBaseUrl: '',
      enableLogging: false,
    );

    testWidgets('shows team members, invites, and Invite FAB for admin', (
      tester,
    ) async {
      final repo = _MockCaregiverRepository();
      when(() => repo.loadMembers(householdId: 'household-1'))
          .thenAnswer((_) async => Success([adminMember, caregiverMember]));
      when(() => repo.loadInvitations(householdId: 'household-1')).thenAnswer(
        (_) async => Success([
          CaregiverInvitation(
            id: 'inv-1',
            householdId: 'household-1',
            email: 'pending@caresync.app',
            role: AppRole.caregiver,
            status: InvitationStatus.pending,
            assignedRecipientIds: const ['recipient-1'],
            expiresAt: DateTime(2027),
          ),
        ]),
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
            caregiverRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: CaregiversScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Team Members (2)'), findsOneWidget);
      expect(find.text('Alex Nurse'), findsOneWidget);
      expect(find.text('pending@caresync.app'), findsOneWidget);
      expect(find.text('Invite Caregiver'), findsOneWidget);
    });

    testWidgets('hides Invite FAB for non-admin caregiver', (tester) async {
      final repo = _MockCaregiverRepository();
      when(() => repo.loadMembers(householdId: 'household-1'))
          .thenAnswer((_) async => Success([adminMember, caregiverMember]));
      when(() => repo.loadInvitations(householdId: 'household-1'))
          .thenAnswer((_) async => const Success([]));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envConfigProvider.overrideWithValue(env),
            appLoggerProvider.overrideWithValue(AppLogger(enabled: false)),
            supabaseInitializedProvider.overrideWithValue(false),
            currentAuthStateProvider.overrideWithValue(
              const AuthAuthenticated(user: caregiverUser),
            ),
            caregiverRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: CaregiversScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Invite Caregiver'), findsNothing);
    });

    testWidgets('AcceptInvitationScreen accepts token from deep link', (
      tester,
    ) async {
      final repo = _MockCaregiverRepository();
      when(() => repo.acceptInvitation(rawToken: 'secure-token-1'))
          .thenAnswer((_) async => Success(caregiverMember));
      when(() => repo.loadMembers(householdId: 'household-1'))
          .thenAnswer((_) async => Success([caregiverMember]));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envConfigProvider.overrideWithValue(env),
            appLoggerProvider.overrideWithValue(AppLogger(enabled: false)),
            supabaseInitializedProvider.overrideWithValue(false),
            caregiverRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: AcceptInvitationScreen(
              initialToken: 'io.caresync.app://invite?token=secure-token-1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(
        find.text('Invitation accepted! Joined as Caregiver.'),
        findsOneWidget,
      );
      verify(() => repo.acceptInvitation(rawToken: 'secure-token-1')).called(1);
    });
  });
}
