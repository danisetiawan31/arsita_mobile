import 'package:arsita_mobile/ui/core/widgets/demo_banner.dart';
import 'package:arsita_mobile/ui/core/widgets/empty_view.dart';
import 'package:arsita_mobile/ui/core/widgets/error_view.dart';
import 'package:arsita_mobile/ui/core/widgets/loading_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Core widgets', () {
    testWidgets('LoadingView shows indicator and message', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: LoadingView())),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memuat...'), findsOneWidget);
    });

    testWidgets('ErrorView shows message and triggers retry', (tester) async {
      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ErrorView(
              message: 'Gagal memuat.',
              onRetry: () => retried = true,
            ),
          ),
        ),
      );

      expect(find.text('Gagal memuat.'), findsOneWidget);
      await tester.tap(find.text('Coba lagi'));
      expect(retried, isTrue);
    });

    testWidgets('ErrorView hides retry button when onRetry is null', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ErrorView())),
      );

      expect(find.text('Coba lagi'), findsNothing);
    });

    testWidgets('EmptyView renders message and optional action', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmptyView(
              message: 'Tidak ada jadwal.',
              action: TextButton(onPressed: () {}, child: const Text('Muat')),
            ),
          ),
        ),
      );

      expect(find.text('Tidak ada jadwal.'), findsOneWidget);
      expect(find.text('Muat'), findsOneWidget);
    });

    testWidgets('DemoBanner is visible only when isDemo is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: DemoBanner(isDemo: true, child: Scaffold(body: Text('Konten'))),
        ),
      );

      expect(find.text('DEMO'), findsOneWidget);
      expect(find.text('Konten'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: DemoBanner(
            isDemo: false,
            child: Scaffold(body: Text('Konten')),
          ),
        ),
      );

      expect(find.text('DEMO'), findsNothing);
      expect(find.text('Konten'), findsOneWidget);
    });
  });
}
