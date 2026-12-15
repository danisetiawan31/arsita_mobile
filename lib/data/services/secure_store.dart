import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persisted authentication token and expiration timestamp.
final class StoredSession {
  const StoredSession({required this.token, required this.expiresAt});

  final String token;
  final DateTime expiresAt;
}

/// Abstract key-value store for sensitive session credentials and fallback IDs.
abstract class SecureStore {
  Future<StoredSession?> readSession();
  Future<void> writeSession(StoredSession session);
  Future<void> clearSession();

  Future<String?> readFallbackDeviceId();
  Future<void> writeFallbackDeviceId(String deviceId);
}

/// [SecureStore] backed by `flutter_secure_storage` (with `encryptedSharedPreferences` off for API 21).
class FlutterSecureStore implements SecureStore {
  FlutterSecureStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: false),
          );

  static const String _tokenKey = 'arsita_session_token';
  static const String _expiresAtKey = 'arsita_session_expires_at';
  static const String _fallbackDeviceIdKey = 'arsita_fallback_device_id';

  final FlutterSecureStorage _storage;

  @override
  Future<StoredSession?> readSession() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      final expiresRaw = await _storage.read(key: _expiresAtKey);
      if (token == null ||
          token.isEmpty ||
          expiresRaw == null ||
          expiresRaw.isEmpty) {
        return null;
      }
      final expiresAt = DateTime.tryParse(expiresRaw)?.toUtc();
      if (expiresAt == null) {
        await clearSession();
        return null;
      }
      return StoredSession(token: token, expiresAt: expiresAt);
    } on PlatformException {
      return null;
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> writeSession(StoredSession session) async {
    try {
      await _storage.write(key: _tokenKey, value: session.token);
      await _storage.write(
        key: _expiresAtKey,
        value: session.expiresAt.toUtc().toIso8601String(),
      );
    } on PlatformException {
      // Best-effort persistence; session remains active in memory.
    } on Exception {
      // Ignore storage write errors so login can proceed.
    }
  }

  @override
  Future<void> clearSession() async {
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _expiresAtKey);
    } on PlatformException {
      // Best-effort cleanup.
    } on Exception {
      // Best-effort cleanup.
    }
  }

  @override
  Future<String?> readFallbackDeviceId() async {
    try {
      final value = await _storage.read(key: _fallbackDeviceIdKey);
      if (value == null || value.trim().isEmpty) return null;
      return value.trim();
    } on PlatformException {
      return null;
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> writeFallbackDeviceId(String deviceId) async {
    try {
      await _storage.write(key: _fallbackDeviceIdKey, value: deviceId);
    } on PlatformException {
      // Best-effort persistence.
    } on Exception {
      // Best-effort persistence.
    }
  }
}
