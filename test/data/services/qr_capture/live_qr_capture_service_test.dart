import 'dart:async';

import 'package:arsita_mobile/data/services/qr_capture/live_qr_capture_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LiveQrCaptureService', () {
    test('first non-empty barcode wins and ignores empty values', () async {
      final service = LiveQrCaptureService();
      final cancel = Completer<void>();

      final future = service.captureAfterPreviewStarted(
        cancelSignal: cancel.future,
      );

      service.onBarcodeDetected('   ');
      service.onBarcodeDetected('QR-TOKEN-1');
      service.onBarcodeDetected('QR-TOKEN-2');

      expect(await future, 'QR-TOKEN-1');
    });

    test('returns null when cancelled before detection', () async {
      final service = LiveQrCaptureService();
      final cancel = Completer<void>();

      final future = service.captureAfterPreviewStarted(
        cancelSignal: cancel.future,
      );
      cancel.complete();

      expect(await future, isNull);
    });
  });
}
