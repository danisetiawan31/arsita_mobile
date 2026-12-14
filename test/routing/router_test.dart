import 'package:arsita_mobile/app.dart';
import 'package:arsita_mobile/config/dependencies.dart';
import 'package:arsita_mobile/routing/router.dart';
import 'package:arsita_mobile/routing/routes.dart';
import 'package:arsita_mobile/ui/home/widgets/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  group('Router', () {
    testWidgets('starts on HomeScreen at Routes.home', (tester) async {
      final router = createRouter(initialLocation: Routes.home);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: providersDevelopment,
          child: ArsitaApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Beranda ARSITA'), findsOneWidget);
    });

    testWidgets('shows Indonesian error view on unknown route and recovers', (
      tester,
    ) async {
      final router = createRouter(initialLocation: '/tidak-ada');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: providersDevelopment,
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
