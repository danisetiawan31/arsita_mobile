import '../../../utils/result.dart';
import '../../../utils/wib_time.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../../services/api/models/auth_dto.dart';
import '../../services/device_id_service.dart';
import '../../services/secure_store.dart';
import 'session_repository.dart';

/// Mutable credential bridge connecting [ApiClient] and [RemoteSessionRepository]
/// without circular dependency injection.
class ApiAuthBridge {
  String? token;
  String? deviceId;
  void Function(ApiException error)? onSessionLost;
}

/// API-backed [SessionRepository] using [SecureStore] and [DeviceIdService].
class RemoteSessionRepository extends SessionRepository {
  RemoteSessionRepository({
    required ApiClient apiClient,
    required SecureStore secureStore,
    required DeviceIdService deviceIdService,
    required ServerClock serverClock,
    ApiAuthBridge? authBridge,
  }) : _apiClient = apiClient,
       _secureStore = secureStore,
       _deviceIdService = deviceIdService,
       _serverClock = serverClock,
       _authBridge = authBridge {
    _authBridge?.onSessionLost = handleSessionLost;
  }

  final ApiClient _apiClient;
  final SecureStore _secureStore;
  final DeviceIdService _deviceIdService;
  final ServerClock _serverClock;
  final ApiAuthBridge? _authBridge;

  SessionStatus _status = SessionStatus.unknown;
  @override
  SessionStatus get status => _status;

  String? _token;
  @override
  String? get token => _token;

  DateTime? _expiresAt;
  @override
  DateTime? get expiresAt => _expiresAt;

  String? _deviceId;
  @override
  String? get deviceId => _deviceId;

  bool _isOfflineNotice = false;
  @override
  bool get isOfflineNotice => _isOfflineNotice;

  ApiException? _sessionLostReason;
  @override
  ApiException? get sessionLostReason => _sessionLostReason;

  @override
  bool get isExpiringSoon {
    final expiry = _expiresAt;
    if (_status != SessionStatus.signedIn || expiry == null) return false;
    final remaining = expiry.difference(_serverClock.now());
    return !remaining.isNegative && remaining < const Duration(hours: 24);
  }

  Future<String> _ensureDeviceId() async {
    final resolved = await _deviceIdService.getDeviceId();
    _deviceId = resolved;
    _authBridge?.deviceId = resolved;
    return resolved;
  }

  void _applySignedIn({
    required String token,
    required DateTime expiresAt,
    required String deviceId,
    required bool offlineNotice,
  }) {
    _token = token;
    _expiresAt = expiresAt;
    _deviceId = deviceId;
    _isOfflineNotice = offlineNotice;
    _sessionLostReason = null;
    _status = SessionStatus.signedIn;
    _authBridge?.token = token;
    _authBridge?.deviceId = deviceId;
  }

  void _applySignedOut({ApiException? lostReason}) {
    _token = null;
    _expiresAt = null;
    _isOfflineNotice = false;
    _sessionLostReason = lostReason;
    _status = SessionStatus.signedOut;
    _authBridge?.token = null;
  }

  @override
  Future<void> restoreSession() async {
    final deviceId = await _ensureDeviceId();
    final stored = await _secureStore.readSession();
    if (stored == null) {
      _applySignedOut();
      notifyListeners();
      return;
    }

    if (!stored.expiresAt.isAfter(_serverClock.now())) {
      await _secureStore.clearSession();
      _applySignedOut();
      notifyListeners();
      return;
    }

    _token = stored.token;
    _expiresAt = stored.expiresAt;
    _authBridge?.token = stored.token;
    _authBridge?.deviceId = deviceId;

    final result = await _apiClient.get(
      '/v1/session',
      fromJson: SessionResponseDto.fromJson,
    );

    switch (result) {
      case Ok<SessionResponseDto>(:final value):
        final updated = StoredSession(
          token: stored.token,
          expiresAt: value.expiresAt,
        );
        await _secureStore.writeSession(updated);
        _applySignedIn(
          token: stored.token,
          expiresAt: value.expiresAt,
          deviceId: deviceId,
          offlineNotice: false,
        );
      case Error<SessionResponseDto>(:final error):
        if (error is ApiException && error.isSessionLost) {
          await _secureStore.clearSession();
          _applySignedOut(lostReason: error);
        } else {
          // Offline, timeout, or transient server error: keep local valid session.
          _applySignedIn(
            token: stored.token,
            expiresAt: stored.expiresAt,
            deviceId: deviceId,
            offlineNotice: true,
          );
        }
    }
    notifyListeners();
  }

  @override
  Future<Result<void>> loginWithPin(String pin) async {
    final deviceId = await _ensureDeviceId();
    final result = await _apiClient.post(
      '/v1/login',
      authenticated: false,
      body: {'pin': pin, 'device_id': deviceId},
      fromJson: LoginResponseDto.fromJson,
    );

    switch (result) {
      case Ok<LoginResponseDto>(:final value):
        await _secureStore.writeSession(
          StoredSession(token: value.token, expiresAt: value.expiresAt),
        );
        _applySignedIn(
          token: value.token,
          expiresAt: value.expiresAt,
          deviceId: deviceId,
          offlineNotice: false,
        );
        notifyListeners();
        return const Result.ok(null);
      case Error<LoginResponseDto>(:final error):
        // Note: INVALID_PIN or DEVICE_MISMATCH during login keeps user signedOut; never clears unrelated valid session if already signed in.
        return Result.error(error);
    }
  }

  @override
  Future<void> logout() async {
    if (_token != null) {
      await _apiClient.delete('/v1/session', fromJson: StatusOkDto.fromJson);
    }
    await _secureStore.clearSession();
    _applySignedOut();
    notifyListeners();
  }

  @override
  void handleSessionLost(ApiException error) {
    if (!error.isSessionLost) return;
    _secureStore.clearSession();
    _applySignedOut(lostReason: error);
    notifyListeners();
  }

  @override
  void clearSessionLostReason() {
    if (_sessionLostReason == null) return;
    _sessionLostReason = null;
    notifyListeners();
  }
}
