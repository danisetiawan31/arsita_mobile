import 'package:arsita_mobile/app.dart';
import 'package:arsita_mobile/config/app_foreground_notifier.dart';
import 'package:arsita_mobile/config/dependencies.dart';
import 'package:arsita_mobile/data/repositories/attendance/attendance_repository.dart';
import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/data/repositories/location/location_repository.dart';
import 'package:arsita_mobile/data/repositories/profile/profile_repository.dart';
import 'package:arsita_mobile/data/repositories/session/session_repository.dart';
import 'package:arsita_mobile/data/services/api/api_exception.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/verify_integrity_use_case.dart';
import 'package:arsita_mobile/ui/home/widgets/home_screen.dart';
import 'package:arsita_mobile/ui/login/widgets/login_screen.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../testing/fakes/fake_attendance_repository.dart';
import '../../../testing/fakes/fake_location_repository.dart';
import '../../../testing/fakes/fake_profile_repository.dart';
import '../../../testing/fakes/fake_session_repository.dart';

Widget _buildAuthTestApp({
  required FakeSessionRepository sessionRepo,
  FakeProfileRepository? profileRepo,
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
      ChangeNotifierProvider<SessionRepository>.value(value: sessionRepo),
      ChangeNotifierProvider<ProfileRepository>.value(
        value: profileRepo ?? FakeProfileRepository(),
      ),
      Provider<AttendanceRepository>(create: (_) => FakeAttendanceRepository()),
      ChangeNotifierProvider<IntegrityRepository>(
        create: (_) =>
            IntegrityRepository(initialStatus: IntegrityStatus.allowed),
      ),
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
    child: const ArsitaApp(),
  );
}

void main() {
  group('LoginScreen and Logout flow', () {
    testWidgets('sixth keypad digit submits once and navigates to HomeScreen', (
      tester,
    ) async {
      final sessionRepo = FakeSessionRepository(
        initialStatus: SessionStatus.signedOut,
      );

      await tester.pumpWidget(_buildAuthTestApp(sessionRepo: sessionRepo));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      for (final d in ['7', '3', '1', '4', '0', '1']) {
        await tester.tap(find.text(d));
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(sessionRepo.submittedPins, ['731401']);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('INVALID_PIN shows server message and clears PIN dots', (
      tester,
    ) async {
      final sessionRepo =
          FakeSessionRepository(initialStatus: SessionStatus.signedOut)
            ..nextLoginResult = const Result.error(
              ApiException(
                code: ApiErrorCode.invalidPin,
                message: 'PIN salah. Jika lupa PIN, hubungi SDM',
              ),
            );

      await tester.pumpWidget(_buildAuthTestApp(sessionRepo: sessionRepo));
      await tester.pumpAndSettle();

      for (final d in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.text(d));
      }
      await tester.pumpAndSettle();

      expect(
        find.text('PIN salah. Jika lupa PIN, hubungi SDM'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('PIN 0 dari 6 digit'), findsOneWidget);
    });

    testWidgets('DEVICE_MISMATCH displays binding guidance and device ID', (
      tester,
    ) async {
      final sessionRepo =
          FakeSessionRepository(
              initialStatus: SessionStatus.signedOut,
              initialDeviceId: 'DEV-ANDROID-XYZ',
            )
            ..nextLoginResult = const Result.error(
              ApiException(
                code: ApiErrorCode.deviceMismatch,
                message: 'Terikat ke perangkat lain.',
              ),
            );

      await tester.pumpWidget(_buildAuthTestApp(sessionRepo: sessionRepo));
      await tester.pumpAndSettle();

      for (final d in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.text(d));
      }
      await tester.pumpAndSettle();

      expect(find.textContaining('hubungi SDM'), findsOneWidget);
      expect(find.text('ID Perangkat: DEV-ANDROID-XYZ'), findsOneWidget);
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

      final sessionRepo = FakeSessionRepository(
        initialStatus: SessionStatus.signedOut,
      );

      await tester.pumpWidget(_buildAuthTestApp(sessionRepo: sessionRepo));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Akun overlay Logout confirmation signs out to LoginScreen', (
      tester,
    ) async {
      final sessionRepo = FakeSessionRepository(
        initialStatus: SessionStatus.signedIn,
      );
      final profileRepo = FakeProfileRepository();

      await tester.pumpWidget(
        _buildAuthTestApp(sessionRepo: sessionRepo, profileRepo: profileRepo),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();
      expect(find.text('Pengaturan Akun'), findsOneWidget);

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Logout'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Ya, Logout'), findsOneWidget);

      await tester.tap(find.text('Ya, Logout'));
      await tester.pumpAndSettle();

      expect(sessionRepo.logoutCalls, 1);
      expect(profileRepo.profile, isNull);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
