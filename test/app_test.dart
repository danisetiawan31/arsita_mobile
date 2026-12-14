import 'package:arsita_mobile/app.dart';
import 'package:arsita_mobile/config/dependencies.dart';
import 'package:arsita_mobile/ui/core/themes/app_theme.dart';
import 'package:arsita_mobile/ui/home/widgets/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  group('ArsitaApp', () {
    testWidgets('uses Indonesian localization, M3 themes, and DEMO banner', (
      tester,
    ) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: providersDevelopment,
          child: const ArsitaApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('DEMO'), findsOneWidget);

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme, AppTheme.lightTheme);
      expect(app.darkTheme, AppTheme.darkTheme);
      expect(app.theme?.useMaterial3, isTrue);
      expect(app.darkTheme?.useMaterial3, isTrue);

      final homeContext = tester.element(find.byType(HomeScreen));
      expect(Localizations.localeOf(homeContext).languageCode, 'id');
      expect(MaterialLocalizations.of(homeContext).cancelButtonLabel, 'Batal');
    });

    testWidgets('hides DEMO banner when remote providers are active', (
      tester,
    ) async {
      await tester.pumpWidget(
        MultiProvider(providers: providersRemote, child: const ArsitaApp()),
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
          providers: providersDevelopment,
          child: const ArsitaApp(key: ValueKey('app')),
        ),
      );
      await tester.pumpAndSettle();

      final initialRouter = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig;

      await tester.pumpWidget(
        MultiProvider(
          providers: providersRemote,
          child: const ArsitaApp(key: ValueKey('app')),
        ),
      );
      await tester.pumpAndSettle();

      final rebuiltRouter = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig;

      expect(identical(initialRouter, rebuiltRouter), isTrue);
    });
  });
}
