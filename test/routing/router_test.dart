import 'package:arsita_mobile/app.dart';
import 'package:arsita_mobile/config/app_foreground_notifier.dart';
import 'package:arsita_mobile/config/dependencies.dart';
import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/data/repositories/location/location_repository.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/verify_integrity_use_case.dart';
import 'package:arsita_mobile/routing/router.dart';
import 'package:arsita_mobile/routing/routes.dart';
import 'package:arsita_mobile/ui/home/widgets/home_screen.dart';
import 'package:arsita_mobile/ui/location_check/widgets/location_check_screen.dart';
import 'package:arsita_mobile/ui/location_gate/widgets/location_blocked_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../testing/fakes/fake_location_repository.dart';

List<SingleChildWidget> _routerProviders({
  required IntegrityRepository integrityRepository,
}) {
  return [
    Provider<AppConfig>.value(
      value: const AppConfig(useFakeRepositories: true),
    ),
    ChangeNotifierProvider<AppForegroundNotifier>(
      create: (_) => AppForegroundNotifier(),
    ),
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
  group('Router', () {
    testWidgets('starts on HomeScreen when allowed at Routes.home', (
      tester,
    ) async {
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final router = createRouter(
        integrityRepository: integrityRepo,
        initialLocation: Routes.home,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(integrityRepository: integrityRepo),
          child: ArsitaApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Beranda ARSITA'), findsOneWidget);
    });

    testWidgets('redirects to LocationBlockedScreen when blocked', (
      tester,
    ) async {
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.blocked,
      );
      final router = createRouter(
        integrityRepository: integrityRepo,
        initialLocation: Routes.home,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(integrityRepository: integrityRepo),
          child: ArsitaApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LocationBlockedScreen), findsOneWidget);
    });

    testWidgets('shows LocationCheckScreen when debug routes are enabled', (
      tester,
    ) async {
      final integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      final router = createRouter(
        integrityRepository: integrityRepo,
        initialLocation: Routes.locationCheck,
        enableDebugRoutes: true,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(integrityRepository: integrityRepo),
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
      final router = createRouter(
        integrityRepository: integrityRepo,
        initialLocation: Routes.locationCheck,
        enableDebugRoutes: false,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(integrityRepository: integrityRepo),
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
      final router = createRouter(
        integrityRepository: integrityRepo,
        initialLocation: '/tidak-ada',
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: _routerProviders(integrityRepository: integrityRepo),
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
