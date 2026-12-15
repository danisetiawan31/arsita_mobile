import 'package:flutter/foundation.dart';

import '../../../utils/result.dart';
import '../../services/api/api_exception.dart';

/// Authentication state governing access to main app routes.
enum SessionStatus { unknown, signedOut, signedIn }

/// Source of truth for authentication session state, token, and device binding.
abstract class SessionRepository extends ChangeNotifier {
  SessionStatus get status;
  String? get token;
  DateTime? get expiresAt;
  String? get deviceId;

  /// True when startup restored a local session while offline / server unreachable.
  bool get isOfflineNotice;

  /// True when an active session expires in less than 24 hours.
  bool get isExpiringSoon;

  /// Non-null when an active session was terminated by `SESSION_EXPIRED` or `DEVICE_MISMATCH`.
  ApiException? get sessionLostReason;

  Future<void> restoreSession();
  Future<Result<void>> loginWithPin(String pin);
  Future<void> logout();
  void handleSessionLost(ApiException error);
  void clearSessionLostReason();
}
