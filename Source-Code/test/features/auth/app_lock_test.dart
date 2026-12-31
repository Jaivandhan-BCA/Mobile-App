import 'package:caresync/core/config/secure_storage_service.dart';
import 'package:caresync/features/auth/data/services/app_lock_service.dart';
import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';

class _InMemorySecureStorage implements SecureStorageService {
  final Map<String, String> _store = <String, String>{};

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<void> deleteAll() async => _store.clear();

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> write({required String key, required String value}) async {
    _store[key] = value;
  }
}

class _MockLocalAuth extends Mock implements LocalAuthentication;

void main() {
  group('AppLockService', () {
    late _InMemorySecureStorage storage;
    late _MockLocalAuth localAuth;
    late AppLockService service;

    setUp(() {
      storage = _InMemorySecureStorage();
      localAuth = _MockLocalAuth();
      when(localAuth.isDeviceSupported).thenAnswer((_) async => false);
      when(() => localAuth.canCheckBiometrics).thenAnswer((_) async => false);
      service = AppLockService(secureStorage: storage, localAuth: localAuth);
    });

    test('validates PIN format (4-6 digits)', () {
      expect(AppLockService.isValidPinFormat('1234'), isTrue);
      expect(AppLockService.isValidPinFormat('123456'), isTrue);
      expect(AppLockService.isValidPinFormat('123'), isFalse);
      expect(AppLockService.isValidPinFormat('12ab'), isFalse);
    });

    test(
      'hashes PIN with salt and verifies without storing plaintext',
      () async {
        await service.setPin(pin: '2468');

        final rawStoredHash = await storage.read('caresync_app_lock_pin_hash');
        expect(rawStoredHash, isNotNull);
        expect(rawStoredHash, isNot('2468'));
        expect(await service.verifyPin('2468'), isTrue);
        expect(await service.verifyPin('9999'), isFalse);

        await service.clearAppLock();
        expect(await service.verifyPin('2468'), isFalse);
      },
    );
  });

  group('AppLockController', () {
    test('triggers temporary cooldown after 5 failed PIN attempts', () async {
      final storage = _InMemorySecureStorage();
      final localAuth = _MockLocalAuth();
      when(localAuth.isDeviceSupported).thenAnswer((_) async => false);
      when(() => localAuth.canCheckBiometrics).thenAnswer((_) async => false);

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          appLockServiceProvider.overrideWithValue(
            AppLockService(secureStorage: storage, localAuth: localAuth),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(appLockControllerProvider.notifier);
      await controller.enablePin(pin: '1357');
      controller.lockIfEnabled();

      for (var i = 0; i < 5; i++) {
        final unlocked = await controller.unlockWithPin('0000');
        expect(unlocked, isFalse);
      }

      final state = container.read(appLockControllerProvider);
      expect(state.failedAttempts, 5);
      expect(state.isTemporarilyBlocked, isTrue);
      expect(await controller.unlockWithPin('1357'), isFalse);
    });
  });
}
