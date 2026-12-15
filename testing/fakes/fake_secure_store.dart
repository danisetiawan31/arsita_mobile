import 'package:arsita_mobile/data/services/secure_store.dart';

/// In-memory configurable [SecureStore] for tests.
class FakeSecureStore implements SecureStore {
  FakeSecureStore({
    StoredSession? initialSession,
    String? initialFallbackDeviceId,
    this.throwOnRead = false,
  }) : _session = initialSession,
       _fallbackDeviceId = initialFallbackDeviceId;

  StoredSession? _session;
  String? _fallbackDeviceId;
  bool throwOnRead;
  int clearCalls = 0;

  @override
  Future<StoredSession?> readSession() async {
    if (throwOnRead) {
      return null;
    }
    return _session;
  }

  @override
  Future<void> writeSession(StoredSession session) async {
    _session = session;
  }

  @override
  Future<void> clearSession() async {
    clearCalls++;
    _session = null;
  }

  @override
  Future<String?> readFallbackDeviceId() async {
    if (throwOnRead) return null;
    return _fallbackDeviceId;
  }

  @override
  Future<void> writeFallbackDeviceId(String deviceId) async {
    _fallbackDeviceId = deviceId;
  }
}
