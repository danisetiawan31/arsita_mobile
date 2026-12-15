import 'package:arsita_mobile/ui/core/themes/app_theme.dart';
import 'package:arsita_mobile/ui/core/widgets/arsita_button.dart';
import 'package:arsita_mobile/ui/core/widgets/arsita_card.dart';
import 'package:arsita_mobile/ui/core/widgets/arsita_confirm_dialog.dart';
import 'package:arsita_mobile/ui/core/widgets/arsita_dialog.dart';
import 'package:arsita_mobile/ui/core/widgets/arsita_select_field.dart';
import 'package:arsita_mobile/ui/core/widgets/arsita_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Arsita core widgets', () {
    testWidgets('ArsitaButton handles loading and disabled states', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                ArsitaButton(label: 'Simpan', onPressed: () => taps++),
                ArsitaButton(
                  label: 'Kirim',
                  isLoading: true,
                  onPressed: () => taps++,
                ),
                const ArsitaButton(label: 'Nonaktif', onPressed: null),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Simpan'));
      await tester.tap(find.text('Kirim'));
      await tester.tap(find.text('Nonaktif'));
      expect(taps, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('ArsitaConfirmDialog uses Batal and returns confirmation', (
      tester,
    ) async {
      bool? confirmed;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  confirmed = await ArsitaConfirmDialog.show(
                    context,
                    title: 'Konfirmasi',
                    message: 'Lanjutkan aksi?',
                    confirmLabel: 'Ya, Lanjutkan',
                    cancelAboveConfirm: true,
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);
      expect(find.text('Ya, Lanjutkan'), findsOneWidget);

      await tester.tap(find.text('Ya, Lanjutkan'));
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);
    });

    testWidgets(
      'ArsitaDialog, ArsitaCard, ArsitaSelectField, ArsitaToast render',
      (tester) async {
        String? selected = 'A';
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ArsitaDialog(
                title: 'Judul Dialog',
                onClose: () {},
                body: ArsitaCard(
                  child: Column(
                    children: [
                      const ArsitaToast(
                        message: 'Berhasil disimpan',
                        kind: ArsitaToastKind.success,
                      ),
                      const SizedBox(height: 12),
                      ArsitaSelectField<String>(
                        label: 'Jenis',
                        value: selected,
                        items: const [
                          DropdownMenuItem(
                            value: 'A',
                            child: Text('Pilihan A'),
                          ),
                          DropdownMenuItem(
                            value: 'B',
                            child: Text('Pilihan B'),
                          ),
                        ],
                        onChanged: (v) => selected = v,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Judul Dialog'), findsOneWidget);
        expect(find.text('Berhasil disimpan'), findsOneWidget);
        expect(find.text('Tutup'), findsOneWidget);
      },
    );
  });
}
