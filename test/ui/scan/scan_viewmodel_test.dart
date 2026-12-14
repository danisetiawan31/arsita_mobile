import 'dart:async';

import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/data/services/qr_capture/qr_capture_service.dart';
import 'package:arsita_mobile/data/services/qr_capture/simulated_qr_capture_service.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/submit_attendance_use_case.dart';
import 'package:arsita_mobile/ui/scan/view_models/scan_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_attendance_repository.dart';
import '../../../testing/fakes/fake_location_repository.dart';

class _ControlledQrCaptureService implements QrCaptureService {
  Completer<String?>? pending;
  int captureCalls = 0;

  @override
  Future<String?> captureAfterPreviewStarted({
    required Future<void> cancelSignal,
  }) {
    captureCalls++;
    final completer = Completer<String?>();
    pending = completer;
    cancelSignal.then((_) {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    });
    return completer.future;
  }
}

void main() {
  group('ScanViewModel', () {
    late FakeLocationRepository locationRepo;
    late IntegrityRepository integrityRepo;
    late FakeAttendanceRepository attendanceRepo;
    late SubmitAttendanceUseCase submitUseCase;

    setUp(() {
      locationRepo = FakeLocationRepository();
      integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      attendanceRepo = FakeAttendanceRepository();
      submitUseCase = SubmitAttendanceUseCase(
        checkLocationUseCase: CheckLocationUseCase(
          locationRepository: locationRepo,
        ),
        integrityRepository: integrityRepo,
        attendanceRepository: attendanceRepo,
      );
    });

    test('starts capture only on preview running and submits once', () async {
      final capture = _ControlledQrCaptureService();
      final vm = ScanViewModel(
        qrCaptureService: capture,
        submitAttendanceUseCase: submitUseCase,
        locationRepository: locationRepo,
      );

      expect(vm.phase, ScanPhase.initializingCamera);
      expect(capture.captureCalls, 0);

      final firstRun = vm.onPreviewRunning();
      final secondRun = vm.onPreviewRunning();
      expect(capture.captureCalls, 1);
      expect(vm.phase, ScanPhase.scanning);

      capture.pending!.complete('QR-1');
      await Future.wait([firstRun, secondRun]);

      expect(vm.phase, ScanPhase.success);
      expect(attendanceRepo.entries.length, 1);
    });

    test('cancelOnFocusLost cancels capture and never submits', () async {
      final capture = _ControlledQrCaptureService();
      final vm = ScanViewModel(
        qrCaptureService: capture,
        submitAttendanceUseCase: submitUseCase,
        locationRepository: locationRepo,
      );

      final runFuture = vm.onPreviewRunning();
      expect(vm.phase, ScanPhase.scanning);

      vm.cancelOnFocusLost();
      await runFuture;

      expect(vm.phase, ScanPhase.cancelled);
      expect(attendanceRepo.entries, isEmpty);
      expect(locationRepo.readCalls, 0);
    });

    test('camera error emits no simulated result', () async {
      final vm = ScanViewModel(
        qrCaptureService: const SimulatedQrCaptureService(delay: Duration.zero),
        submitAttendanceUseCase: submitUseCase,
        locationRepository: locationRepo,
      );

      vm.onCameraError(QrCameraError.permissionDenied);

      expect(vm.phase, ScanPhase.cameraDenied);
      expect(attendanceRepo.entries, isEmpty);
    });

    test('retrySubmit succeeds after fixing location issue', () async {
      locationRepo.setSample(
        const LocationCheckSample(
          failureReason: LocationFailureReason.serviceDisabled,
          signals: DeviceSignals.unknown(),
        ),
      );
      final vm = ScanViewModel(
        qrCaptureService: const SimulatedQrCaptureService(delay: Duration.zero),
        submitAttendanceUseCase: submitUseCase,
        locationRepository: locationRepo,
      );

      await vm.onPreviewRunning();
      expect(vm.phase, ScanPhase.locationIssue);
      expect(attendanceRepo.entries, isEmpty);

      locationRepo.setSample(
        LocationCheckSample(
          fix: LocationFix(
            latitude: -6.2,
            longitude: 106.8,
            accuracyMeters: 5.0,
            timestamp: DateTime.now(),
            isMocked: false,
          ),
          signals: const DeviceSignals.unknown(),
        ),
      );
      await vm.retrySubmit();

      expect(vm.phase, ScanPhase.success);
      expect(attendanceRepo.entries.length, 1);
    });
  });
}
