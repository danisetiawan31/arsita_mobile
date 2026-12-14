import 'package:flutter/foundation.dart';

import '../../../domain/models/location_verdict.dart';

/// Gate state controlling whether the user can access app routes.
enum IntegrityStatus { checking, allowed, blocked }

/// Source of truth for device location integrity gate state.
///
/// Startup, app resume, and attendance submission all report verdicts here.
class IntegrityRepository extends ChangeNotifier {
  IntegrityRepository({
    IntegrityStatus initialStatus = IntegrityStatus.checking,
  }) : _status = initialStatus;

  IntegrityStatus _status;
  IntegrityStatus get status => _status;

  bool _isRechecking = false;
  bool get isRechecking => _isRechecking;

  bool _needsAndroid5MockSwitchHint = false;
  bool get needsAndroid5MockSwitchHint => _needsAndroid5MockSwitchHint;

  String? _blockDetail;
  String? get blockDetail => _blockDetail;

  void setRechecking(bool value) {
    if (_isRechecking == value) return;
    _isRechecking = value;
    notifyListeners();
  }

  /// Applies the startup/resume/blocked state transition table for [verdict].
  void reportVerdict(LocationVerdict verdict) {
    final wasBlocked = _status == IntegrityStatus.blocked;

    switch (verdict) {
      case LocationVerdictOk():
        _status = IntegrityStatus.allowed;
        _needsAndroid5MockSwitchHint = false;
        _blockDetail = null;
      case LocationVerdictRejected(
        :final reason,
        :final message,
        :final guidance,
      ):
        final isMockSignal =
            reason == LocationRejectionReason.mockedFix ||
            reason == LocationRejectionReason.mockLocationSwitchOn;
        if (isMockSignal) {
          _status = IntegrityStatus.blocked;
          if (reason == LocationRejectionReason.mockLocationSwitchOn) {
            _needsAndroid5MockSwitchHint = true;
          }
          _blockDetail = wasBlocked ? '$message $guidance' : null;
        } else if (wasBlocked) {
          // Stay blocked so turning location off or denying permission cannot bypass the gate.
          _status = IntegrityStatus.blocked;
          _blockDetail = '$message $guidance';
        } else {
          // Allow unverified at launch/resume so honest indoor users reach menu features.
          _status = IntegrityStatus.allowed;
          _needsAndroid5MockSwitchHint = false;
          _blockDetail = null;
        }
    }

    _isRechecking = false;
    notifyListeners();
  }

  /// Applies the unverified/error row of the gate transition table.
  void reportError(Object error) {
    final wasBlocked = _status == IntegrityStatus.blocked;
    if (wasBlocked) {
      _status = IntegrityStatus.blocked;
      _blockDetail =
          'Gagal memeriksa lokasi perangkat. Pastikan GPS aktif tanpa lokasi tiruan lalu tekan Periksa ulang.';
    } else {
      _status = IntegrityStatus.allowed;
      _needsAndroid5MockSwitchHint = false;
      _blockDetail = null;
    }
    _isRechecking = false;
    notifyListeners();
  }
}
