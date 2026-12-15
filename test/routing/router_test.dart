import 'package:arsita_mobile/app.dart';
import 'package:arsita_mobile/config/app_foreground_notifier.dart';
import 'package:arsita_mobile/config/dependencies.dart';
import 'package:arsita_mobile/data/repositories/attendance/attendance_repository.dart';
import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/data/repositories/location/location_repository.dart';
import 'package:arsita_mobile/data/repositories/profile/profile_repository.dart';
import 'package:arsita_mobile/data/repositories/session/session_repository.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/verify_integrity_use_case.dart';
import 'package:arsita_mobile/routing/router.dart';
import 'package:arsita_mobile/routing/routes.dart';
import 'package:arsita_mobile/ui/home/widgets/home_screen.dart';
import 'package:arsita_mobile/ui/location_check/widgets/location_check_screen.dart';
import 'package:arsita_mobile/ui/location_gate/widgets/checking_screen.dart';
import 'package:arsita_mobile/ui/location_gate/widgets/location_blocked_screen.dart';
import 'package:arsita_mobile/ui/login/widgets/login_screen.dart';
import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../testing/fakes/fake_attendance_repository.dart';
import '../../testing/fakes/fake_location_repository.dart';
import '../../testing/fakes/fake_profile_repository.dart';
import '../../testing/fakes/fake_session_repository.dart';

List<SingleChildWidget> _routerProviders({
  required IntegrityRepository integrityRepository,
  required SessionRepository sessionRepository,
}) {
  return [
    Provider<AppConfig>.value(
      value: const AppConfig(useFakeRepositories: true),
    ),
    ChangeNotifierProvider<AppForegroundNotifier>(
      create: (_) => AppForegroundNotifier(),
    ),
    ChangeNotifierProvider<ServerClock>(create: (_) => ServerClock()),
    ChangeNotifierProvider<SessionRepository>.value(value: sessionRepository),
    ChangeNotifierProvider<ProfileRepository>(
      create: (_) => FakeProfileRepository(),
    ),
    Provider<AttendanceRepository>(create: (_) => FakeAttendanceRepository()),
    ChangeNotifierProvider<IntegrityRepository>.value(
      value: integrityRepository,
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
  ];
}

void main() {
  group('Router gate + session combinations', () {
    for (final sessionStatus in SessionStatus.values) {
      testWidgets(
        'checking gate overrides session ($sessionStatus) to CheckingScreen',
        (tester) async {
          final integrityRepo = IntegrityRepository(
            initialStatus: IntegrityStatus.checking,
          );
          final sessionRepo = FakeSessionRepository(
            initialStatus: sessionStatus,
          );
          final router = createRouter(
            integrityRepository: integrityRepo,
            sessionRepository: sessionRepo,
            initialLocation: Routes.home,
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            MultiProvider(
              providers: _routerProviders(
                integrityRepository: integrityRepo,
                sessionRepository: sessionRepo,
              ),
              child: ArsitaApp(router: router),
            ),
          );
          await tester.pump();

          expect(find.byType(CheckingScreen), findsOneWidget);
        },
      );

      testWidgets(
        'blocked gate overrides session ($sessionStatus) to LocationBlockedScreen',
        (tester) async {
          final integrityRepo = IntegrityRepository(
            initialStatus: IntegrityStatus.blocked,
          );
          final sessionRepo = FakeSessionRepository(
            initialStatus: sessionStatus,
          );
          final router = createRouter(
            integrityRepository: integrityRepo,
            sessionRepository: sessionRepo,
            initialLocation: Routes.home,
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            MultiProvider(
              providers: _routerProviders(
                integrityRepository: integrityRepo,
                sessionRepository: sessionRepo,
              ),
              child: ArsitaApp(router: router),
            ),
          );
          await tester.pump();

          expect(find.byType(LocationBlockedScreen), findsOneWidget);
        },
      );
    }

    testWidgets('allowed + unknown session shows restoring loader', (
      tester,
    ) async {
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final sessionRepo = FakeSessionRepository(
        initialStatus: SessionStatus.unknown,
      );
      final router = createRouter(
        integrityRepository: integrityRepo,
        sessionRepository: sessionRepo,
        initialLocation: Routes.home,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(
            integrityRepository: integrityRepo,
            sessionRepository: sessionRepo,
          ),
          child: ArsitaApp(router: router),
        ),
      );
      await tester.pump();

      expect(find.text('Memeriksa sesi...'), findsOneWidget);
    });

    testWidgets('allowed + signedOut routes to LoginScreen', (tester) async {
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final sessionRepo = FakeSessionRepository(
        initialStatus: SessionStatus.signedOut,
      );
      final router = createRouter(
        integrityRepository: integrityRepo,
        sessionRepository: sessionRepo,
        initialLocation: Routes.home,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(
            integrityRepository: integrityRepo,
            sessionRepository: sessionRepo,
          ),
          child: ArsitaApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('allowed + signedIn on /login redirects to HomeScreen', (
      tester,
    ) async {
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final sessionRepo = FakeSessionRepository(
        initialStatus: SessionStatus.signedIn,
      );
      final router = createRouter(
        integrityRepository: integrityRepo,
        sessionRepository: sessionRepo,
        initialLocation: Routes.login,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(
            integrityRepository: integrityRepo,
            sessionRepository: sessionRepo,
          ),
          child: ArsitaApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('Router debug and unknown routes', () {
    testWidgets('shows LocationCheckScreen when debug routes are enabled', (
      tester,
    ) async {
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final sessionRepo = FakeSessionRepository();
      final router = createRouter(
        integrityRepository: integrityRepo,
        sessionRepository: sessionRepo,
        initialLocation: Routes.locationCheck,
        enableDebugRoutes: true,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(
            integrityRepository: integrityRepo,
            sessionRepository: sessionRepo,
          ),
          child: ArsitaApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LocationCheckScreen), findsOneWidget);
    });

    testWidgets('hides LocationCheckScreen when debug routes are disabled', (
      tester,
    ) async {
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final sessionRepo = FakeSessionRepository();
      final router = createRouter(
        integrityRepository: integrityRepo,
        sessionRepository: sessionRepo,
        initialLocation: Routes.locationCheck,
        enableDebugRoutes: false,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(
            integrityRepository: integrityRepo,
            sessionRepository: sessionRepo,
          ),
          child: ArsitaApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halaman tidak ditemukan.'), findsOneWidget);
    });

    testWidgets('shows Indonesian error view on unknown route and recovers', (
      tester,
    ) async {
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final sessionRepo = FakeSessionRepository();
      final router = createRouter(
        integrityRepository: integrityRepo,
        sessionRepository: sessionRepo,
        initialLocation: '/tidak-ada',
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(
            integrityRepository: integrityRepo,
            sessionRepository: sessionRepo,
          ),
          child: ArsitaApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halaman tidak ditemukan.'), findsOneWidget);
      await tester.tap(find.text('Kembali ke beranda'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });
}
