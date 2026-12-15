import 'dart:async';

import 'package:arsita_mobile/app.dart';
import 'package:arsita_mobile/config/app_foreground_notifier.dart';
import 'package:arsita_mobile/config/dependencies.dart';
import 'package:arsita_mobile/data/repositories/attendance/attendance_repository.dart';
import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/data/repositories/location/location_repository.dart';
import 'package:arsita_mobile/data/repositories/profile/profile_repository.dart';
import 'package:arsita_mobile/data/repositories/session/session_repository.dart';
import 'package:arsita_mobile/data/services/qr_capture/qr_capture_service.dart';
import 'package:arsita_mobile/data/services/qr_capture/simulated_qr_capture_service.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/submit_attendance_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/verify_integrity_use_case.dart';
import 'package:arsita_mobile/routing/routes.dart';
import 'package:arsita_mobile/ui/home/widgets/home_screen.dart';
import 'package:arsita_mobile/ui/location_gate/widgets/location_blocked_screen.dart';
import 'package:arsita_mobile/ui/scan/view_models/scan_viewmodel.dart';
import 'package:arsita_mobile/ui/scan/widgets/mobile_scanner_preview.dart';
import 'package:arsita_mobile/ui/scan/widgets/scan_screen.dart';
import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../testing/fakes/fake_attendance_repository.dart';
import '../../../testing/fakes/fake_location_repository.dart';
import '../../../testing/fakes/fake_profile_repository.dart';
import '../../../testing/fakes/fake_session_repository.dart';

class _DelayedFakeQrCaptureService extends QrCaptureService {
  Completer<String?>? pending;

  @override
  Future<String?> captureAfterPreviewStarted({
    required Future<void> cancelSignal,
  }) {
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

QrScannerPreviewBuilder _immediatePreviewBuilder({QrCameraError? error}) {
  return (
    BuildContext context, {
    required VoidCallback onPreviewRunning,
    required void Function(QrCameraError error) onCameraError,
    void Function(String rawValue)? onQrDetected,
  }) {
    return _FakeCameraPreviewWidget(
      onMount: () {
        if (error != null) {
          onCameraError(error);
        } else {
          onPreviewRunning();
        }
      },
    );
  };
}

class _FakeCameraPreviewWidget extends StatefulWidget {
  const _FakeCameraPreviewWidget({required this.onMount});

  final VoidCallback onMount;

  @override
  State<_FakeCameraPreviewWidget> createState() =>
      _FakeCameraPreviewWidgetState();
}

class _FakeCameraPreviewWidgetState extends State<_FakeCameraPreviewWidget> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onMount();
    });
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(color: Colors.black);
}

Widget _buildScanTestApp({
  required FakeLocationRepository locationRepo,
  required IntegrityRepository integrityRepo,
  required FakeAttendanceRepository attendanceRepo,
  required QrCaptureService qrCaptureService,
  required QrScannerPreviewBuilder previewBuilder,
  bool isDemo = true,
}) {
  return MultiProvider(
    providers: [
      Provider<AppConfig>.value(
        value: AppConfig(
          useFakeRepositories: isDemo,
          apiBaseUrl: isDemo ? '' : 'https://api.example.test',
        ),
      ),
      ChangeNotifierProvider<AppForegroundNotifier>(
        create: (_) => AppForegroundNotifier(),
      ),
      ChangeNotifierProvider<ServerClock>(create: (_) => ServerClock()),
      ChangeNotifierProvider<SessionRepository>(
        create: (_) => FakeSessionRepository(),
      ),
      ChangeNotifierProvider<ProfileRepository>(
        create: (_) => FakeProfileRepository(),
      ),
      ChangeNotifierProvider<IntegrityRepository>.value(value: integrityRepo),
      Provider<LocationRepository>.value(value: locationRepo),
      Provider<CheckLocationUseCase>(
        create: (context) =>
            CheckLocationUseCase(locationRepository: context.read()),
      ),
      Provider<VerifyIntegrityUseCase>(
        create: (context) => VerifyIntegrityUseCase(
          checkLocationUseCase: context.read(),
          locationRepository: context.read(),
          integrityRepository: context.read(),
        ),
      ),
      Provider<QrCaptureService>.value(value: qrCaptureService),
      Provider<QrScannerPreviewBuilder>.value(value: previewBuilder),
      Provider<AttendanceRepository>.value(value: attendanceRepo),
      Provider<SubmitAttendanceUseCase>(
        create: (context) => SubmitAttendanceUseCase(
          checkLocationUseCase: context.read(),
          integrityRepository: context.read(),
          attendanceRepository: context.read(),
        ),
      ),
    ],
    child: const ArsitaApp(),
  );
}

void main() {
  group('QR scanner screen', () {
    testWidgets(
      'completes simulated scan with SIMULASI label and returns to home',
      (tester) async {
        final locationRepo = FakeLocationRepository();
        final integrityRepo = IntegrityRepository(
          initialStatus: IntegrityStatus.allowed,
        );
        final attendanceRepo = FakeAttendanceRepository();

        await tester.pumpWidget(
          _buildScanTestApp(
            locationRepo: locationRepo,
            integrityRepo: integrityRepo,
            attendanceRepo: attendanceRepo,
            qrCaptureService: const SimulatedQrCaptureService(
              delay: Duration.zero,
            ),
            previewBuilder: _immediatePreviewBuilder(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mulai Scan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(ScanScreen), findsOneWidget);
        expect(find.text('Presensi berhasil'), findsOneWidget);
        expect(attendanceRepo.submissions.length, 1);

        // Wait for the 1.15s auto-close timer to pop back to HomeScreen.
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'mocked at submit never calls attendance repository and shows warning',
      (tester) async {
        final locationRepo = FakeLocationRepository();
        final integrityRepo = IntegrityRepository(
          initialStatus: IntegrityStatus.allowed,
        );
        final attendanceRepo = FakeAttendanceRepository();
        final qrCapture = _DelayedFakeQrCaptureService();

        await tester.pumpWidget(
          _buildScanTestApp(
            locationRepo: locationRepo,
            integrityRepo: integrityRepo,
            attendanceRepo: attendanceRepo,
            qrCaptureService: qrCapture,
            previewBuilder: _immediatePreviewBuilder(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mulai Scan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Arahkan ke barcode presensi'), findsOneWidget);

        // User starts Fake GPS during the scan delay.
        locationRepo.setSample(
          LocationCheckSample(
            fix: LocationFix(
              latitude: -6.2,
              longitude: 106.8,
              accuracyMeters: 5.0,
              timestamp: DateTime.now(),
              isMocked: true,
            ),
            signals: const DeviceSignals.unknown(),
          ),
        );
        qrCapture.pending!.complete('SIMULASI-QR-PRESENSI');
        await tester.pumpAndSettle();

        expect(attendanceRepo.submissions, isEmpty);
        expect(find.byType(LocationBlockedScreen), findsOneWidget);
        expect(find.text('Lokasi tiruan terdeteksi'), findsOneWidget);
      },
    );

    testWidgets('location off at submit does not submit and allows retry', (
      tester,
    ) async {
      final locationRepo = FakeLocationRepository();
      locationRepo.setSample(
        const LocationCheckSample(
          failureReason: LocationFailureReason.serviceDisabled,
          signals: DeviceSignals.unknown(),
        ),
      );
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final attendanceRepo = FakeAttendanceRepository();

      await tester.pumpWidget(
        _buildScanTestApp(
          locationRepo: locationRepo,
          integrityRepo: integrityRepo,
          attendanceRepo: attendanceRepo,
          qrCaptureService: const SimulatedQrCaptureService(
            delay: Duration.zero,
          ),
          previewBuilder: _immediatePreviewBuilder(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mulai Scan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      expect(attendanceRepo.submissions, isEmpty);
      expect(find.text('Presensi Belum Dapat Dikirim'), findsOneWidget);
      expect(find.text('Buka Pengaturan Lokasi'), findsOneWidget);

      // Fix GPS and retry.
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
      await tester.tap(find.text('Coba Lagi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(attendanceRepo.submissions.length, 1);
      expect(find.text('Presensi berhasil'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();
    });

    testWidgets('cancelling by leaving screen during delay does not submit', (
      tester,
    ) async {
      final locationRepo = FakeLocationRepository();
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final attendanceRepo = FakeAttendanceRepository();
      final qrCapture = _DelayedFakeQrCaptureService();

      await tester.pumpWidget(
        _buildScanTestApp(
          locationRepo: locationRepo,
          integrityRepo: integrityRepo,
          attendanceRepo: attendanceRepo,
          qrCaptureService: qrCapture,
          previewBuilder: _immediatePreviewBuilder(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mulai Scan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Arahkan ke barcode presensi'), findsOneWidget);

      // Leave the scan screen back to home before QR is read.
      final scanContext = tester.element(find.byType(ScanScreen));
      scanContext.go(Routes.home);
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(attendanceRepo.submissions, isEmpty);
    });

    testWidgets(
      'camera denied shows message and settings button with no simulated result',
      (tester) async {
        final locationRepo = FakeLocationRepository();
        final integrityRepo = IntegrityRepository(
          initialStatus: IntegrityStatus.allowed,
        );
        final attendanceRepo = FakeAttendanceRepository();

        await tester.pumpWidget(
          _buildScanTestApp(
            locationRepo: locationRepo,
            integrityRepo: integrityRepo,
            attendanceRepo: attendanceRepo,
            qrCaptureService: const SimulatedQrCaptureService(
              delay: Duration.zero,
            ),
            previewBuilder: _immediatePreviewBuilder(
              error: QrCameraError.permissionDenied,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mulai Scan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Izin Kamera Ditolak'), findsOneWidget);
        expect(find.text('Buka Pengaturan Aplikasi'), findsOneWidget);
        expect(attendanceRepo.submissions, isEmpty);

        await tester.tap(find.text('Buka Pengaturan Aplikasi'));
        await tester.pump();
        expect(locationRepo.openAppSettingsCalls, 1);
      },
    );

    testWidgets('SIMULASI chip is hidden when not in demo build', (
      tester,
    ) async {
      final locationRepo = FakeLocationRepository();
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final attendanceRepo = FakeAttendanceRepository();
      final qrCapture = _DelayedFakeQrCaptureService();

      await tester.pumpWidget(
        _buildScanTestApp(
          locationRepo: locationRepo,
          integrityRepo: integrityRepo,
          attendanceRepo: attendanceRepo,
          qrCaptureService: qrCapture,
          previewBuilder: _immediatePreviewBuilder(),
          isDemo: false,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mulai Scan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(ScanScreen), findsOneWidget);
      expect(find.text('SIMULASI'), findsNothing);
    });

    testWidgets('renders without overflow at 320x568 with 1.3x text scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final locationRepo = FakeLocationRepository();
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final attendanceRepo = FakeAttendanceRepository();
      final qrCapture = _DelayedFakeQrCaptureService();

      await tester.pumpWidget(
        _buildScanTestApp(
          locationRepo: locationRepo,
          integrityRepo: integrityRepo,
          attendanceRepo: attendanceRepo,
          qrCaptureService: qrCapture,
          previewBuilder: _immediatePreviewBuilder(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mulai Scan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(ScanScreen), findsOneWidget);
    });
  });
}
