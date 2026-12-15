import 'dart:async';

import 'qr_capture_service.dart';

/// Real [QrCaptureService] fed by `MobileScanner`'s `onDetect` callback.
///
/// The first non-empty barcode value wins for a capture session.
class LiveQrCaptureService extends QrCaptureService {
  Completer<String?>? _activeCapture;

  @override
  Future<String?> captureAfterPreviewStarted({
    required Future<void> cancelSignal,
  }) {
    final previous = _activeCapture;
    if (previous != null && !previous.isCompleted) {
      previous.complete(null);
    }

    final completer = Completer<String?>();
    _activeCapture = completer;

    cancelSignal.then((_) {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
      if (identical(_activeCapture, completer)) {
        _activeCapture = null;
      }
    });

    return completer.future;
  }

  @override
  void onBarcodeDetected(String rawValue) {
    if (rawValue.trim().isEmpty) return;
    final completer = _activeCapture;
    if (completer != null && !completer.isCompleted) {
      completer.complete(rawValue);
      _activeCapture = null;
    }
  }
}
