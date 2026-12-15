import '../data/repositories/session/session_repository.dart';
import '../data/services/api/api_exception.dart';
import '../utils/result.dart';
import '../utils/wib_time.dart';

/// In-memory [SessionRepository] for demo mode (`main_development.dart`).
class DemoSessionRepository extends SessionRepository {
  DemoSessionRepository({
    required ServerClock serverClock,
    SessionStatus initialStatus = SessionStatus.signedOut,
    String demoDeviceId = 'DEMO-DEVICE-001',
  }) : _serverClock = serverClock,
       _status = initialStatus,
       _deviceId = demoDeviceId;

  final ServerClock _serverClock;

  SessionStatus _status;
  @override
  SessionStatus get status => _status;

  String? _token;
  @override
  String? get token => _token;

  DateTime? _expiresAt;
  @override
  DateTime? get expiresAt => _expiresAt;

  final String _deviceId;
  @override
  String? get deviceId => _deviceId;

  @override
  bool get isOfflineNotice => false;

  @override
  bool get isExpiringSoon {
    final expiry = _expiresAt;
    if (_status != SessionStatus.signedIn || expiry == null) return false;
    final remaining = expiry.difference(_serverClock.now());
    return !remaining.isNegative && remaining < const Duration(hours: 24);
  }

  ApiException? _sessionLostReason;
  @override
  ApiException? get sessionLostReason => _sessionLostReason;

  @override
  Future<void> restoreSession() async {
    if (_status == SessionStatus.unknown) {
      _status = SessionStatus.signedOut;
      notifyListeners();
    }
  }

  @override
  Future<Result<void>> loginWithPin(String pin) async {
    if (pin.length != 6) {
      return const Result.error(
        ApiException(
          code: ApiErrorCode.invalidPin,
          message: 'PIN harus 6 digit.',
        ),
      );
    }
    _token = 'demo-session-token';
    _expiresAt = _serverClock.now().add(const Duration(days: 7));
    _sessionLostReason = null;
    _status = SessionStatus.signedIn;
    notifyListeners();
    return const Result.ok(null);
  }

  @override
  Future<void> logout() async {
    _token = null;
    _expiresAt = null;
    _status = SessionStatus.signedOut;
    notifyListeners();
  }

  @override
  void handleSessionLost(ApiException error) {
    _token = null;
    _expiresAt = null;
    _sessionLostReason = error;
    _status = SessionStatus.signedOut;
    notifyListeners();
  }

  @override
  void clearSessionLostReason() {
    if (_sessionLostReason == null) return;
    _sessionLostReason = null;
    notifyListeners();
  }
}
