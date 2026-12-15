import 'package:arsita_mobile/app.dart';
import 'package:arsita_mobile/config/app_foreground_notifier.dart';
import 'package:arsita_mobile/config/dependencies.dart';
import 'package:arsita_mobile/data/repositories/attendance/attendance_repository.dart';
import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/data/repositories/location/location_repository.dart';
import 'package:arsita_mobile/data/repositories/profile/profile_repository.dart';
import 'package:arsita_mobile/data/repositories/session/session_repository.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/verify_integrity_use_case.dart';
import 'package:arsita_mobile/routing/router.dart';
import 'package:arsita_mobile/routing/routes.dart';
import 'package:arsita_mobile/ui/core/widgets/arsita_confirm_dialog.dart';
import 'package:arsita_mobile/ui/core/widgets/arsita_dialog.dart';
import 'package:arsita_mobile/ui/home/widgets/home_screen.dart';
import 'package:arsita_mobile/ui/location_gate/widgets/location_blocked_screen.dart';
import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../testing/fakes/fake_attendance_repository.dart';
import '../../../testing/fakes/fake_location_repository.dart';
import '../../../testing/fakes/fake_profile_repository.dart';
import '../../../testing/fakes/fake_session_repository.dart';

Widget _buildShellApp({
  required IntegrityRepository integrityRepo,
  required ServerClock clock,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  final sessionRepo = FakeSessionRepository();
  final router = createRouter(
    navigatorKey: navigatorKey,
    integrityRepository: integrityRepo,
    sessionRepository: sessionRepo,
    initialLocation: Routes.home,
  );
  return MultiProvider(
    providers: [
      Provider<AppConfig>.value(
        value: const AppConfig(useFakeRepositories: true),
      ),
      ChangeNotifierProvider<AppForegroundNotifier>(
        create: (_) => AppForegroundNotifier(),
      ),
      ChangeNotifierProvider<ServerClock>.value(value: clock),
      ChangeNotifierProvider<SessionRepository>.value(value: sessionRepo),
      ChangeNotifierProvider<ProfileRepository>(
        create: (_) => FakeProfileRepository(),
      ),
      Provider<AttendanceRepository>(create: (_) => FakeAttendanceRepository()),
      ChangeNotifierProvider<IntegrityRepository>.value(value: integrityRepo),
      Provider<LocationRepository>(create: (_) => FakeLocationRepository()),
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
    child: ArsitaApp(router: router),
  );
}

void main() {
  group('ArsitaShell and overlays', () {
    for (final size in [const Size(320, 568), const Size(360, 640)]) {
      testWidgets(
        'renders without overflow at ${size.width.toInt()}x${size.height.toInt()} with 1.3x text scale',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          final clock = ServerClock();
          clock.syncFromHttpDateHeader('Mon, 14 Dec 2026 01:12:00 GMT');
          final integrityRepo = IntegrityRepository(
            initialStatus: IntegrityStatus.allowed,
          );

          await tester.pumpWidget(
            _buildShellApp(integrityRepo: integrityRepo, clock: clock),
          );
          await tester.pumpAndSettle();

          expect(find.byType(HomeScreen), findsOneWidget);
          expect(find.text('WIB'), findsOneWidget);
        },
      );
    }

    testWidgets('each bottom nav item opens and closes its overlay', (
      tester,
    ) async {
      final clock = ServerClock();
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );

      await tester.pumpWidget(
        _buildShellApp(integrityRepo: integrityRepo, clock: clock),
      );
      await tester.pumpAndSettle();

      const items = [
        ('Riwayat', 'Riwayat Presensi', 'Segera hadir'),
        ('Jadwal', 'Jadwal Kerja', 'Segera hadir'),
        ('Akun', 'Pengaturan Akun', 'Logout'),
        ('Pengajuan', 'Pengajuan', 'Segera hadir'),
        ('Slip Gaji', 'Slip Gaji', 'Segera hadir'),
      ];

      for (final (navLabel, dialogTitle, bodyText) in items) {
        await tester.tap(find.text(navLabel).last);
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(ArsitaDialog),
            matching: find.text(dialogTitle),
          ),
          findsOneWidget,
        );
        expect(find.text(bodyText), findsOneWidget);

        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        expect(find.byType(ArsitaDialog), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);
      }
    });

    testWidgets('system back closes overlay instead of exiting app', (
      tester,
    ) async {
      final clock = ServerClock();
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        _buildShellApp(
          integrityRepo: integrityRepo,
          clock: clock,
          navigatorKey: navKey,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Riwayat Presensi'), findsOneWidget);

      await navKey.currentState!.maybePop();
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Presensi'), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets(
      'integrity block while an overlay is open leaves only /blocked',
      (tester) async {
        final clock = ServerClock();
        final integrityRepo = IntegrityRepository(
          initialStatus: IntegrityStatus.allowed,
        );

        await tester.pumpWidget(
          _buildShellApp(integrityRepo: integrityRepo, clock: clock),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Jadwal'));
        await tester.pumpAndSettle();
        expect(find.text('Jadwal Kerja'), findsOneWidget);

        integrityRepo.reportVerdict(
          LocationVerdict.rejected(
            reason: LocationRejectionReason.mockedFix,
            message: 'Lokasi palsu',
            guidance: 'Matikan fake GPS',
            fix: LocationFix(
              latitude: -6.2,
              longitude: 106.8,
              accuracyMeters: 5,
              timestamp: DateTime.utc(2026),
              isMocked: true,
            ),
            signals: const DeviceSignals.unknown(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LocationBlockedScreen), findsOneWidget);
        expect(find.text('Jadwal Kerja'), findsNothing);
      },
    );

    testWidgets(
      'integrity block while a confirm dialog is open leaves only /blocked',
      (tester) async {
        final clock = ServerClock();
        final integrityRepo = IntegrityRepository(
          initialStatus: IntegrityStatus.allowed,
        );
        final navKey = GlobalKey<NavigatorState>();

        await tester.pumpWidget(
          _buildShellApp(
            integrityRepo: integrityRepo,
            clock: clock,
            navigatorKey: navKey,
          ),
        );
        await tester.pumpAndSettle();

        // Open an imperative confirm dialog on top of the home screen.
        ArsitaConfirmDialog.show(
          navKey.currentContext!,
          title: 'Konfirmasi Uji',
          message: 'Apakah Anda yakin?',
          confirmLabel: 'Ya',
        );
        await tester.pumpAndSettle();
        expect(find.text('Konfirmasi Uji'), findsOneWidget);

        integrityRepo.reportVerdict(
          LocationVerdict.rejected(
            reason: LocationRejectionReason.mockedFix,
            message: 'Lokasi palsu',
            guidance: 'Matikan fake GPS',
            fix: LocationFix(
              latitude: -6.2,
              longitude: 106.8,
              accuracyMeters: 5,
              timestamp: DateTime.utc(2026),
              isMocked: true,
            ),
            signals: const DeviceSignals.unknown(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LocationBlockedScreen), findsOneWidget);
        expect(find.text('Konfirmasi Uji'), findsNothing);
      },
    );
  });
}
