import 'package:arsita_mobile/data/repositories/session/session_repository.dart';
import 'package:arsita_mobile/data/services/api/api_exception.dart';
import 'package:arsita_mobile/utils/result.dart';

/// Configurable fake [SessionRepository] for unit and widget tests.
class FakeSessionRepository extends SessionRepository {
  FakeSessionRepository({
    SessionStatus initialStatus = SessionStatus.signedIn,
    String? initialToken = 'fake-token',
    DateTime? initialExpiresAt,
    String? initialDeviceId = 'FAKE-DEVICE-001',
    this.isOfflineNotice = false,
    this.isExpiringSoon = false,
    this.autoRestore = false,
    ApiException? initialSessionLostReason,
  }) : _status = initialStatus,
       _token = initialStatus == SessionStatus.signedIn ? initialToken : null,
       _expiresAt = initialExpiresAt,
       _deviceId = initialDeviceId,
       _sessionLostReason = initialSessionLostReason;

  SessionStatus _status;
  @override
  SessionStatus get status => _status;

  String? _token;
  @override
  String? get token => _token;

  DateTime? _expiresAt;
  @override
  DateTime? get expiresAt => _expiresAt;

  final String? _deviceId;
  @override
  String? get deviceId => _deviceId;

  @override
  bool isOfflineNotice;

  @override
  bool isExpiringSoon;

  bool autoRestore;

  ApiException? _sessionLostReason;
  @override
  ApiException? get sessionLostReason => _sessionLostReason;

  Result<void>? nextLoginResult;
  final List<String> submittedPins = [];
  int logoutCalls = 0;

  void setStatus(SessionStatus next, {ApiException? lostReason}) {
    _status = next;
    _sessionLostReason = lostReason;
    if (next == SessionStatus.signedOut) {
      _token = null;
      _expiresAt = null;
    }
    notifyListeners();
  }

  @override
  Future<void> restoreSession() async {
    if (autoRestore && _status == SessionStatus.unknown) {
      _status = SessionStatus.signedOut;
      notifyListeners();
    }
  }

  @override
  Future<Result<void>> loginWithPin(String pin) async {
    submittedPins.add(pin);
    final configured = nextLoginResult;
    if (configured != null) {
      if (configured is Ok<void>) {
        _token = 'fake-token';
        _status = SessionStatus.signedIn;
        _sessionLostReason = null;
        notifyListeners();
      }
      return configured;
    }
    _token = 'fake-token';
    _status = SessionStatus.signedIn;
    _sessionLostReason = null;
    notifyListeners();
    return const Result.ok(null);
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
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
