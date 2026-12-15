/// Captures a QR token once the camera preview is actively running.
abstract class QrCaptureService {
  /// Waits for a QR token after the camera preview starts.
  ///
  /// Returns `null` if [cancelSignal] completes before a token is emitted.
  Future<String?> captureAfterPreviewStarted({
    required Future<void> cancelSignal,
  });

  /// Notifies the service when the camera preview detects a non-empty barcode.
  void onBarcodeDetected(String rawValue) {}
}
