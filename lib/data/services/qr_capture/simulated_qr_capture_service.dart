import 'dart:async';

import 'qr_capture_service.dart';

/// Simulated QR capture that ignores real barcodes and emits a fake token after [delay].
class SimulatedQrCaptureService implements QrCaptureService {
  const SimulatedQrCaptureService({
    this.delay = const Duration(milliseconds: 1500),
    this.simulatedToken = 'SIMULASI-QR-PRESENSI',
  });

  final Duration delay;
  final String simulatedToken;

  @override
  void onBarcodeDetected(String rawValue) {}

  @override
  Future<String?> captureAfterPreviewStarted({
    required Future<void> cancelSignal,
  }) async {
    final completer = Completer<String?>();
    Timer? timer;

    cancelSignal.then((_) {
      if (!completer.isCompleted) {
        timer?.cancel();
        completer.complete(null);
      }
    });

    timer = Timer(delay, () {
      if (!completer.isCompleted) {
        completer.complete(simulatedToken);
      }
    });

    return completer.future;
  }
}
