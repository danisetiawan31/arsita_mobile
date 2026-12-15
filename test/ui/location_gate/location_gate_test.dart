import 'dart:async';

import 'package:arsita_mobile/utils/result.dart';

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
import 'package:arsita_mobile/ui/location_gate/widgets/checking_screen.dart';
import 'package:arsita_mobile/ui/location_gate/widgets/location_blocked_screen.dart';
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

Widget _buildGateTestApp({
  required FakeLocationRepository locationRepository,
  required IntegrityRepository integrityRepository,
}) {
  return MultiProvider(
    providers: [
      Provider<AppConfig>.value(
        value: const AppConfig(useFakeRepositories: true),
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
      ChangeNotifierProvider<IntegrityRepository>.value(
        value: integrityRepository,
      ),
      Provider<LocationRepository>.value(value: locationRepository),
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
      Provider<QrCaptureService>(
        create: (_) =>
            const SimulatedQrCaptureService(delay: Duration(seconds: 5)),
      ),
      Provider<QrScannerPreviewBuilder>.value(
        value:
            (
              context, {
              required onPreviewRunning,
              required onCameraError,
              onQrDetected,
            }) => const ColoredBox(color: Colors.black),
      ),
      Provider<AttendanceRepository>(create: (_) => FakeAttendanceRepository()),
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
  group('Startup gate and warning screen', () {
    testWidgets('shows permission explanation before system prompt', (
      tester,
    ) async {
      final locationRepo = FakeLocationRepository(
        requiresPermissionExplanation: true,
      );
      final integrityRepo = IntegrityRepository();

      await tester.pumpWidget(
        _buildGateTestApp(
          locationRepository: locationRepo,
          integrityRepository: integrityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CheckingScreen), findsOneWidget);
      expect(find.text('Izin Lokasi Diperlukan'), findsOneWidget);
      expect(locationRepo.readCalls, 0);

      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      expect(locationRepo.readCalls, 1);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('blocked at launch on mocked fix shows warning with no menu', (
      tester,
    ) async {
      final locationRepo = FakeLocationRepository();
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
      final integrityRepo = IntegrityRepository();

      await tester.pumpWidget(
        _buildGateTestApp(
          locationRepository: locationRepo,
          integrityRepository: integrityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LocationBlockedScreen), findsOneWidget);
      expect(find.text('Lokasi tiruan terdeteksi'), findsOneWidget);
      expect(find.text('Periksa ulang'), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    });

    testWidgets('blocked while on /scan redirects to warning on resume', (
      tester,
    ) async {
      final locationRepo = FakeLocationRepository();
      final integrityRepo = IntegrityRepository();

      await tester.pumpWidget(
        _buildGateTestApp(
          locationRepository: locationRepo,
          integrityRepository: integrityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      await tester.tap(find.text('Mulai Scan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(ScanScreen), findsOneWidget);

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

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(locationRepo.lastAllowPermissionRequest, isFalse);
      expect(find.byType(LocationBlockedScreen), findsOneWidget);
      expect(find.byType(ScanScreen), findsNothing);
    });

    testWidgets(
      'back cannot leave warning and denied permission stays blocked',
      (tester) async {
        final locationRepo = FakeLocationRepository();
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
        final integrityRepo = IntegrityRepository();

        await tester.pumpWidget(
          _buildGateTestApp(
            locationRepository: locationRepo,
            integrityRepository: integrityRepo,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(LocationBlockedScreen), findsOneWidget);

        // System back must not leave the warning screen.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(LocationBlockedScreen), findsOneWidget);

        // Turning location off / denying permission keeps the gate blocked.
        locationRepo.setSample(
          const LocationCheckSample(
            failureReason: LocationFailureReason.permissionDenied,
            signals: DeviceSignals.unknown(),
          ),
        );
        await tester.tap(find.text('Periksa ulang'));
        await tester.pumpAndSettle();

        expect(find.byType(LocationBlockedScreen), findsOneWidget);
        expect(find.textContaining('Izin akses lokasi'), findsOneWidget);
        expect(find.byType(HomeScreen), findsNothing);
      },
    );

    testWidgets('shows Android 5.x mock switch hint when flagged', (
      tester,
    ) async {
      final locationRepo = FakeLocationRepository();
      locationRepo.setSample(
        LocationCheckSample(
          fix: LocationFix(
            latitude: -6.2,
            longitude: 106.8,
            accuracyMeters: 5.0,
            timestamp: DateTime.now(),
            isMocked: false,
          ),
          signals: const DeviceSignals(mockLocationSwitch: true, sdkInt: 21),
        ),
      );
      final integrityRepo = IntegrityRepository();

      await tester.pumpWidget(
        _buildGateTestApp(
          locationRepository: locationRepo,
          integrityRepository: integrityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LocationBlockedScreen), findsOneWidget);
      expect(find.textContaining('Izinkan lokasi tiruan'), findsOneWidget);

      // Valid fix unblocks into the menu.
      locationRepo.setSample(
        LocationCheckSample(
          fix: LocationFix(
            latitude: -6.2,
            longitude: 106.8,
            accuracyMeters: 5.0,
            timestamp: DateTime.now(),
            isMocked: false,
          ),
          signals: const DeviceSignals(mockLocationSwitch: false, sdkInt: 21),
        ),
      );
      await tester.tap(find.text('Periksa ulang'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('checking screen shows Memeriksa perangkat... while running', (
      tester,
    ) async {
      final completer = Completer<LocationCheckSample>();
      final locationRepo = _PendingLocationRepository(completer.future);
      final integrityRepo = IntegrityRepository();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppConfig>.value(
              value: const AppConfig(useFakeRepositories: true),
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
            Provider<AttendanceRepository>(
              create: (_) => FakeAttendanceRepository(),
            ),
            ChangeNotifierProvider<IntegrityRepository>.value(
              value: integrityRepo,
            ),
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
          ],
          child: const ArsitaApp(),
        ),
      );
      await tester.pump();

      expect(find.text('Memeriksa perangkat...'), findsOneWidget);

      completer.complete(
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
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  testWidgets('navigate via context.go to /scan stays gated', (tester) async {
    final locationRepo = FakeLocationRepository();
    final integrityRepo = IntegrityRepository(
      initialStatus: IntegrityStatus.allowed,
    );

    await tester.pumpWidget(
      _buildGateTestApp(
        locationRepository: locationRepo,
        integrityRepository: integrityRepo,
      ),
    );
    await tester.pumpAndSettle();

    final homeContext = tester.element(find.byType(HomeScreen));
    homeContext.go(Routes.scan);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(ScanScreen), findsOneWidget);
  });
}

class _PendingLocationRepository extends FakeLocationRepository {
  _PendingLocationRepository(this._pending);

  final Future<LocationCheckSample> _pending;

  @override
  Future<Result<LocationCheckSample>> readLocationSample({
    bool allowPermissionRequest = true,
    Duration? timeoutOverride,
  }) async {
    return Result.ok(await _pending);
  }
}
