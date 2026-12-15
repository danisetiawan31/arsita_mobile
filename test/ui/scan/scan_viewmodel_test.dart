import 'dart:async';

import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/data/services/api/api_exception.dart';
import 'package:arsita_mobile/data/services/qr_capture/qr_capture_service.dart';
import 'package:arsita_mobile/data/services/qr_capture/simulated_qr_capture_service.dart';
import 'package:arsita_mobile/domain/models/attendance.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/submit_attendance_use_case.dart';
import 'package:arsita_mobile/ui/scan/view_models/scan_viewmodel.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_attendance_repository.dart';
import '../../../testing/fakes/fake_location_repository.dart';

class _ControlledQrCaptureService extends QrCaptureService {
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
        successCloseDelay: const Duration(milliseconds: 5),
      );
      addTearDown(vm.dispose);

      expect(vm.phase, ScanPhase.initializingCamera);
      expect(capture.captureCalls, 0);

      final firstRun = vm.onPreviewRunning();
      final secondRun = vm.onPreviewRunning();
      expect(capture.captureCalls, 1);
      expect(vm.phase, ScanPhase.scanning);

      capture.pending!.complete('QR-1');
      await Future.wait([firstRun, secondRun]);

      expect(vm.phase, ScanPhase.success);
      expect(attendanceRepo.submissions.length, 1);
    });

    test('cancelOnFocusLost cancels capture and never submits', () async {
      final capture = _ControlledQrCaptureService();
      final vm = ScanViewModel(
        qrCaptureService: capture,
        submitAttendanceUseCase: submitUseCase,
        locationRepository: locationRepo,
      );
      addTearDown(vm.dispose);

      final runFuture = vm.onPreviewRunning();
      expect(vm.phase, ScanPhase.scanning);

      vm.cancelOnFocusLost();
      await runFuture;

      expect(vm.phase, ScanPhase.cancelled);
      expect(attendanceRepo.submissions, isEmpty);
    });

    test('camera error emits no simulated result', () async {
      final vm = ScanViewModel(
        qrCaptureService: const SimulatedQrCaptureService(delay: Duration.zero),
        submitAttendanceUseCase: submitUseCase,
        locationRepository: locationRepo,
      );
      addTearDown(vm.dispose);

      vm.onCameraError(QrCameraError.permissionDenied);

      expect(vm.phase, ScanPhase.cameraDenied);
      expect(attendanceRepo.submissions, isEmpty);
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
        successCloseDelay: const Duration(milliseconds: 5),
      );
      addTearDown(vm.dispose);

      await vm.onPreviewRunning();
      expect(vm.phase, ScanPhase.locationIssue);
      expect(attendanceRepo.submissions, isEmpty);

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
      expect(attendanceRepo.submissions.length, 1);
    });

    test(
      'auto_closed true reports closing old shift instead of checked in',
      () async {
        attendanceRepo.nextScanResult = Result.ok(
          ScanResult(
            attendanceId: 10,
            status: 'pulang',
            scannedAt: DateTime.utc(2026, 12, 14, 1, 0),
            autoClosed: true,
            message: 'Shift lama ditutup',
            retryAfterSeconds: 30,
          ),
        );

        final vm = ScanViewModel(
          qrCaptureService: const SimulatedQrCaptureService(
            delay: Duration.zero,
          ),
          submitAttendanceUseCase: submitUseCase,
          locationRepository: locationRepo,
          successCloseDelay: const Duration(milliseconds: 5),
        );
        addTearDown(vm.dispose);

        await vm.onPreviewRunning();
        expect(vm.phase, ScanPhase.success);
        expect(vm.feedbackTitle, 'Shift Lama Ditutup');
        expect(vm.feedbackMessage, contains('scan lagi'));

        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(vm.pendingReturnOutcome?.kind, ScanReturnKind.autoClosed);
      },
    );

    test('QR_USED and QR_INACTIVE reopen the camera automatically', () async {
      for (final code in [ApiErrorCode.qrUsed, ApiErrorCode.qrInactive]) {
        attendanceRepo.nextScanResult = Result.error(
          ApiException(code: code, message: 'QR kadaluarsa'),
        );
        final capture = _ControlledQrCaptureService();
        final vm = ScanViewModel(
          qrCaptureService: capture,
          submitAttendanceUseCase: submitUseCase,
          locationRepository: locationRepo,
          errorCloseDelay: const Duration(milliseconds: 10),
        );
        addTearDown(vm.dispose);

        final run = vm.onPreviewRunning();
        capture.pending!.complete('QR-OLD');
        await run;

        expect(vm.phase, ScanPhase.autoReopening);
        await Future<void>.delayed(const Duration(milliseconds: 25));
        expect(vm.phase, ScanPhase.initializingCamera);
        expect(vm.previewGeneration, 1);
      }
    });

    test('INVALID_QR allows manual rescan', () async {
      attendanceRepo.nextScanResult = const Result.error(
        ApiException(code: ApiErrorCode.invalidQr, message: 'QR tidak valid'),
      );
      final vm = ScanViewModel(
        qrCaptureService: const SimulatedQrCaptureService(delay: Duration.zero),
        submitAttendanceUseCase: submitUseCase,
        locationRepository: locationRepo,
      );
      addTearDown(vm.dispose);

      await vm.onPreviewRunning();
      expect(vm.phase, ScanPhase.canRescan);

      vm.restartScan();
      expect(vm.phase, ScanPhase.initializingCamera);
    });

    test(
      'OUTSIDE_RADIUS, LOCATION_INACTIVE, GPS_BLOCKED stop scan with location error',
      () async {
        for (final code in [
          ApiErrorCode.outsideRadius,
          ApiErrorCode.locationInactive,
          ApiErrorCode.gpsBlocked,
        ]) {
          attendanceRepo.nextScanResult = Result.error(
            ApiException(code: code, message: 'Lokasi ditolak: $code'),
          );
          final vm = ScanViewModel(
            qrCaptureService: const SimulatedQrCaptureService(
              delay: Duration.zero,
            ),
            submitAttendanceUseCase: submitUseCase,
            locationRepository: locationRepo,
            errorCloseDelay: const Duration(milliseconds: 5),
          );
          addTearDown(vm.dispose);

          await vm.onPreviewRunning();
          expect(vm.phase, ScanPhase.stoppedError);
          await Future<void>.delayed(const Duration(milliseconds: 20));
          expect(vm.pendingReturnOutcome?.isLocationError, isTrue);
        }
      },
    );

    test(
      'SCAN_COOLDOWN returns cooldown seconds and MIN_WORK shows hours and minutes',
      () async {
        attendanceRepo.nextScanResult = const Result.error(
          ApiException(
            code: ApiErrorCode.scanCooldown,
            message: 'Tunggu jeda',
            retryAfterSeconds: 24,
          ),
        );
        final vmCooldown = ScanViewModel(
          qrCaptureService: const SimulatedQrCaptureService(
            delay: Duration.zero,
          ),
          submitAttendanceUseCase: submitUseCase,
          locationRepository: locationRepo,
          errorCloseDelay: const Duration(milliseconds: 5),
        );
        addTearDown(vmCooldown.dispose);
        await vmCooldown.onPreviewRunning();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(vmCooldown.pendingReturnOutcome?.kind, ScanReturnKind.cooldown);
        expect(vmCooldown.pendingReturnOutcome?.cooldownSeconds, 24);

        attendanceRepo.nextScanResult = const Result.error(
          ApiException(
            code: ApiErrorCode.minWork,
            message: 'Belum 3 jam',
            retryAfterSeconds: 5400,
          ),
        );
        final vmMinWork = ScanViewModel(
          qrCaptureService: const SimulatedQrCaptureService(
            delay: Duration.zero,
          ),
          submitAttendanceUseCase: submitUseCase,
          locationRepository: locationRepo,
          errorCloseDelay: const Duration(milliseconds: 5),
        );
        addTearDown(vmMinWork.dispose);
        await vmMinWork.onPreviewRunning();
        expect(vmMinWork.feedbackMessage, contains('1 jam 30 menit'));
      },
    );

    test('timeout after resend sets Status presensi belum pasti', () async {
      attendanceRepo.nextScanResult = const Result.error(
        ApiException.timeout(),
      );
      final vm = ScanViewModel(
        qrCaptureService: const SimulatedQrCaptureService(delay: Duration.zero),
        submitAttendanceUseCase: submitUseCase,
        locationRepository: locationRepo,
        errorCloseDelay: const Duration(milliseconds: 5),
      );
      addTearDown(vm.dispose);

      await vm.onPreviewRunning();
      expect(vm.feedbackTitle, 'Status presensi belum pasti');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(vm.pendingReturnOutcome?.kind, ScanReturnKind.uncertain);
    });
  });
}
