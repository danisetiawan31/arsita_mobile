import 'dart:async';

import 'package:arsita_mobile/data/services/qr_capture/simulated_qr_capture_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SimulatedQrCaptureService', () {
    test('emits simulated token after delay when not cancelled', () async {
      const service = SimulatedQrCaptureService(delay: Duration.zero);
      final cancel = Completer<void>();

      final token = await service.captureAfterPreviewStarted(
        cancelSignal: cancel.future,
      );

      expect(token, 'SIMULASI-QR-PRESENSI');
    });

    test(
      'returns null immediately when cancelled before delay completes',
      () async {
        const service = SimulatedQrCaptureService(delay: Duration(seconds: 5));
        final cancel = Completer<void>();

        final future = service.captureAfterPreviewStarted(
          cancelSignal: cancel.future,
        );
        cancel.complete();

        final token = await future;
        expect(token, isNull);
      },
    );
  });
}
