/// Standardized error codes from the ARSITA REST API and client transport.
abstract final class ApiErrorCode {
  // Client transport codes
  static const String offline = 'CLIENT_OFFLINE';
  static const String timeout = 'CLIENT_TIMEOUT';
  static const String unreadableResponse = 'CLIENT_UNREADABLE_RESPONSE';
  static const String missingConfiguration = 'CLIENT_MISSING_CONFIGURATION';

  // Contract HTTP error codes
  static const String invalidInput = 'INVALID_INPUT';
  static const String invalidRequest = 'INVALID_REQUEST';
  static const String sessionExpired = 'SESSION_EXPIRED';
  static const String invalidPin = 'INVALID_PIN';
  static const String deviceMismatch = 'DEVICE_MISMATCH';
  static const String invalidQr = 'INVALID_QR';
  static const String outsideRadius = 'OUTSIDE_RADIUS';
  static const String locationInactive = 'LOCATION_INACTIVE';
  static const String gpsBlocked = 'GPS_BLOCKED';
  static const String leaveNotPending = 'LEAVE_NOT_PENDING';
  static const String notFound = 'NOT_FOUND';
  static const String methodNotAllowed = 'METHOD_NOT_ALLOWED';
  static const String qrUsed = 'QR_USED';
  static const String qrInactive = 'QR_INACTIVE';
  static const String scanCooldown = 'SCAN_COOLDOWN';
  static const String minWork = 'MIN_WORK';
  static const String leaveOverlap = 'LEAVE_OVERLAP';
  static const String unsupportedMediaType = 'UNSUPPORTED_MEDIA_TYPE';
  static const String pinLimit = 'PIN_LIMIT';
  static const String payrollPending = 'PAYROLL_PENDING';
  static const String unavailable = 'UNAVAILABLE';
  static const String readOnly = 'READ_ONLY';
  static const String txDeadlock = 'TX_DEADLOCK';
  static const String leaveSchemaPending = 'LEAVE_SCHEMA_PENDING';
}

/// Typed exception returned inside [Result.error] for API and transport failures.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.retryAfterSeconds,
    this.httpStatus,
  });

  const ApiException.offline()
    : code = ApiErrorCode.offline,
      message =
          'Tidak dapat terhubung ke server. Periksa koneksi internet atau jaringan RS Anda.',
      retryAfterSeconds = null,
      httpStatus = null;

  const ApiException.timeout()
    : code = ApiErrorCode.timeout,
      message = 'Koneksi ke server melebihi batas waktu. Silakan coba lagi.',
      retryAfterSeconds = null,
      httpStatus = null;

  const ApiException.unreadableResponse({this.httpStatus})
    : code = ApiErrorCode.unreadableResponse,
      message = 'Respons dari server tidak dapat dibaca.',
      retryAfterSeconds = null;

  final String code;
  final String message;
  final int? retryAfterSeconds;
  final int? httpStatus;

  bool get isSessionLost =>
      code == ApiErrorCode.sessionExpired ||
      code == ApiErrorCode.deviceMismatch;

  bool get isNetworkFailure =>
      code == ApiErrorCode.offline || code == ApiErrorCode.timeout;

  @override
  String toString() =>
      'ApiException(code: $code, httpStatus: $httpStatus, retryAfterSeconds: $retryAfterSeconds)';
}
