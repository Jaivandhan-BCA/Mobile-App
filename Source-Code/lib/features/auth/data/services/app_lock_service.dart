import 'dart:convert';
import 'dart:math';

import 'package:caresync/core/config/secure_storage_service.dart';
import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Immutable snapshot of the local App Lock configuration and lock status.
class AppLockState extends Equatable {
  const AppLockState({
    required this.isEnabled,
    required this.isLocked,
    required this.biometricsEnabled,
    required this.biometricsAvailable,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  const AppLockState.initial()
    : isEnabled = false,
      isLocked = false,
      biometricsEnabled = false,
      biometricsAvailable = false,
      failedAttempts = 0,
      lockedUntil = null;

  final bool isEnabled;
  final bool isLocked;
  final bool biometricsEnabled;
  final bool biometricsAvailable;
  final int failedAttempts;
  final DateTime? lockedUntil;

  bool get isTemporarilyBlocked =>
      lockedUntil != null && DateTime.now().isBefore(lockedUntil!);

  AppLockState copyWith({
    bool? isEnabled,
    bool? isLocked,
    bool? biometricsEnabled,
    bool? biometricsAvailable,
    int? failedAttempts,
    DateTime? lockedUntil,
    bool clearLockedUntil = false,
  }) {
    return AppLockState(
      isEnabled: isEnabled ?? this.isEnabled,
      isLocked: isLocked ?? this.isLocked,
      biometricsEnabled: biometricsEnabled ?? this.biometricsEnabled,
      biometricsAvailable: biometricsAvailable ?? this.biometricsAvailable,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: clearLockedUntil ? null : (lockedUntil ?? this.lockedUntil),
    );
  }

  @override
  List<Object?> get props => [
    isEnabled,
    isLocked,
    biometricsEnabled,
    biometricsAvailable,
    failedAttempts,
    lockedUntil,
  ];
}

/// Manages local PIN hashing (salted SHA-256 in [SecureStorageService]) and
/// optional biometric unlock via [LocalAuthentication].
class AppLockService {
  AppLockService({
    required SecureStorageService secureStorage,
    LocalAuthentication? localAuth,
  }) : _secureStorage = secureStorage,
       _localAuth = localAuth ?? LocalAuthentication();

  final SecureStorageService _secureStorage;
  final LocalAuthentication _localAuth;

  static const String _pinHashKey = 'caresync_app_lock_pin_hash';
  static const String _pinSaltKey = 'caresync_app_lock_pin_salt';
  static const String _biometricsKey = 'caresync_app_lock_biometrics';
  static const int maxAttemptsBeforeCooldown = 5;
  static const Duration cooldownDuration = Duration(seconds: 30);

  Future<AppLockState> loadInitialState() async {
    final hash = await _secureStorage.read(_pinHashKey);
    final biometricsRaw = await _secureStorage.read(_biometricsKey);
    final isEnabled = hash != null && hash.isNotEmpty;
    final biometricsAvailable = await canCheckBiometrics();

    return AppLockState(
      isEnabled: isEnabled,
      isLocked: isEnabled,
      biometricsEnabled: isEnabled && biometricsRaw == 'true',
      biometricsAvailable: biometricsAvailable,
    );
  }

  Future<bool> canCheckBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported && canCheck;
    } on PlatformException {
      return false;
    }
  }

  Future<void> setPin({
    required String pin,
    bool enableBiometrics = false,
  }) async {
    if (!isValidPinFormat(pin)) {
      throw ArgumentError('PIN must be 4 to 6 digits.');
    }

    final salt = _generateSalt();
    final hash = _hashPin(pin, salt);
    await _secureStorage.write(key: _pinSaltKey, value: salt);
    await _secureStorage.write(key: _pinHashKey, value: hash);
    await _secureStorage.write(
      key: _biometricsKey,
      value: enableBiometrics ? 'true' : 'false',
    );
  }

  Future<bool> verifyPin(String pin) async {
    final salt = await _secureStorage.read(_pinSaltKey);
    final expectedHash = await _secureStorage.read(_pinHashKey);
    if (salt == null || expectedHash == null) return false;

    final actualHash = _hashPin(pin, salt);
    return _constantTimeEquals(actualHash, expectedHash);
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Unlock CareSync to access care records',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } on PlatformException {
      return false;
    }
  }

  Future<void> setBiometricsEnabled({required bool enabled}) async {
    await _secureStorage.write(
      key: _biometricsKey,
      value: enabled ? 'true' : 'false',
    );
  }

  Future<void> clearAppLock() async {
    await _secureStorage.delete(_pinHashKey);
    await _secureStorage.delete(_pinSaltKey);
    await _secureStorage.delete(_biometricsKey);
  }

  static bool isValidPinFormat(String pin) =>
      RegExp(r'^\d{4,6}$').hasMatch(pin);

  static String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hashPin(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin');
    return sha256.convert(bytes).toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
