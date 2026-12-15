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
import 'package:arsita_mobile/ui/core/themes/app_theme.dart';
import 'package:arsita_mobile/ui/home/widgets/home_screen.dart';
import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../testing/fakes/fake_attendance_repository.dart';
import '../testing/fakes/fake_location_repository.dart';
import '../testing/fakes/fake_profile_repository.dart';
import '../testing/fakes/fake_session_repository.dart';

List<SingleChildWidget> _testProviders({
  required bool useFakeRepositories,
  String apiBaseUrl = 'https://api.example.test',
}) {
  return [
    Provider<AppConfig>.value(
      value: AppConfig(
        useFakeRepositories: useFakeRepositories,
        apiBaseUrl: apiBaseUrl,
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
    Provider<AttendanceRepository>(create: (_) => FakeAttendanceRepository()),
    ChangeNotifierProvider<IntegrityRepository>(
      create: (_) => IntegrityRepository(),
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
  group('ArsitaApp', () {
    testWidgets('uses Indonesian localization, M3 themes, and DEMO banner', (
      tester,
    ) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: _testProviders(useFakeRepositories: true),
          child: const ArsitaApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('DEMO'), findsOneWidget);

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme, AppTheme.lightTheme);
      expect(app.darkTheme, isNull);
      expect(app.themeMode, ThemeMode.light);
      expect(app.theme?.useMaterial3, isTrue);

      final homeContext = tester.element(find.byType(HomeScreen));
      expect(Localizations.localeOf(homeContext).languageCode, 'id');
      expect(MaterialLocalizations.of(homeContext).cancelButtonLabel, 'Batal');
    });

    testWidgets('hides DEMO banner when remote providers are active', (
      tester,
    ) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: _testProviders(useFakeRepositories: false),
          child: const ArsitaApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('DEMO'), findsNothing);
    });

    testWidgets('keeps the same GoRouter instance across rebuilds', (
      tester,
    ) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: _testProviders(useFakeRepositories: true),
          child: const ArsitaApp(key: ValueKey('app')),
        ),
      );
      await tester.pumpAndSettle();

      final initialRouter = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig;

      await tester.pumpWidget(
        MultiProvider(
          providers: _testProviders(useFakeRepositories: false),
          child: const ArsitaApp(key: ValueKey('app')),
        ),
      );
      await tester.pumpAndSettle();

      final rebuiltRouter = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig;

      expect(identical(initialRouter, rebuiltRouter), isTrue);
    });

    testWidgets(
      'shows clear error screen when server URL is missing in remote mode',
      (tester) async {
        await tester.pumpWidget(
          MultiProvider(
            providers: _testProviders(
              useFakeRepositories: false,
              apiBaseUrl: '',
            ),
            child: const ArsitaApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('API_BASE_URL'), findsOneWidget);
      },
    );
  });
}
