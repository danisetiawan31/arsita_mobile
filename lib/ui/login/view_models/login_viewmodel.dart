import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/session/session_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../utils/result.dart';

/// ViewModel driving [LoginScreen] (6-digit PIN entry, error states, and PIN lockout countdown).
class LoginViewModel extends ChangeNotifier {
  LoginViewModel({required SessionRepository sessionRepository})
    : _sessionRepository = sessionRepository {
    _hydrateSessionLostReason();
  }

  static const int pinLength = 6;

  final SessionRepository _sessionRepository;

  String _pin = '';
  String get pin => _pin;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  bool _loginSuccess = false;
  bool get loginSuccess => _loginSuccess;

  String? _errorTitle;
  String? get errorTitle => _errorTitle;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _boundDeviceId;
  String? get boundDeviceId => _boundDeviceId;

  int _lockoutSecondsRemaining = 0;
  int get lockoutSecondsRemaining => _lockoutSecondsRemaining;

  bool get isKeypadDisabled => _isSubmitting || _lockoutSecondsRemaining > 0;

  Timer? _lockoutTimer;
  bool _disposed = false;

  void _hydrateSessionLostReason() {
    final reason = _sessionRepository.sessionLostReason;
    if (reason == null) return;
    _applyApiError(reason);
  }

  void appendDigit(String digit) {
    if (_disposed || isKeypadDisabled) return;
    if (digit.length != 1 ||
        digit.codeUnitAt(0) < 48 ||
        digit.codeUnitAt(0) > 57) {
      return;
    }
    if (_pin.length >= pinLength) return;

    _pin += digit;
    _loginSuccess = false;
    notifyListeners();

    if (_pin.length == pinLength) {
      unawaited(_submitCurrentPin());
    }
  }

  void backspace() {
    if (_disposed || isKeypadDisabled || _pin.isEmpty) return;
    _pin = _pin.substring(0, _pin.length - 1);
    notifyListeners();
  }

  void clearPin() {
    if (_disposed || isKeypadDisabled || _pin.isEmpty) return;
    _pin = '';
    notifyListeners();
  }

  Future<void> _submitCurrentPin() async {
    if (_disposed || _isSubmitting || _pin.length != pinLength) return;

    _isSubmitting = true;
    _errorTitle = null;
    _errorMessage = null;
    _boundDeviceId = null;
    _loginSuccess = false;
    notifyListeners();

    final submitted = _pin;
    final result = await _sessionRepository.loginWithPin(submitted);
    if (_disposed) return;

    _isSubmitting = false;
    switch (result) {
      case Ok<void>():
        _pin = '';
        _loginSuccess = true;
        _sessionRepository.clearSessionLostReason();
      case Error<void>(:final error):
        _pin = '';
        if (error is ApiException) {
          _applyApiError(error);
        } else {
          _errorTitle = 'Login Gagal';
          _errorMessage = 'Gagal terhubung ke server. Silakan coba lagi.';
        }
    }
    notifyListeners();
  }

  void _applyApiError(ApiException error) {
    switch (error.code) {
      case ApiErrorCode.invalidPin:
        _errorTitle = 'Login Gagal';
        _errorMessage = error.message;
      case ApiErrorCode.pinLimit:
        final seconds = error.retryAfterSeconds ?? 60;
        _startLockoutTimer(seconds);
        _errorTitle = 'Terlalu Banyak Percobaan';
        _errorMessage = error.message;
      case ApiErrorCode.deviceMismatch:
        _errorTitle = 'Perangkat Tidak Cocok';
        _errorMessage =
            '${error.message} Akun ini terikat pada perangkat lain. Silakan hubungi SDM.';
        _boundDeviceId = _sessionRepository.deviceId;
      case ApiErrorCode.sessionExpired:
        _errorTitle = 'Sesi Berakhir';
        _errorMessage = error.message;
      default:
        _errorTitle = 'Login Gagal';
        _errorMessage = error.message;
    }
  }

  void _startLockoutTimer(int seconds) {
    _lockoutTimer?.cancel();
    _lockoutSecondsRemaining = seconds > 0 ? seconds : 0;
    if (_lockoutSecondsRemaining == 0) return;

    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      if (_lockoutSecondsRemaining <= 1) {
        _lockoutSecondsRemaining = 0;
        timer.cancel();
      } else {
        _lockoutSecondsRemaining--;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _lockoutTimer?.cancel();
    super.dispose();
  }
}
