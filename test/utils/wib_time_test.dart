import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WibTime', () {
    test('parses server ISO timestamp without zone as WIB (UTC+7)', () {
      final instant = WibTime.parse('2026-12-14T08:00:00');
      expect(instant.isUtc, isTrue);
      expect(instant, DateTime.utc(2026, 12, 14, 1, 0, 0));
      expect(WibTime.formatTime(instant), '08:00');
      expect(WibTime.formatDate(instant), 'Senin, 14 Desember 2026');
      expect(
        WibTime.formatHeaderDateTime(instant),
        'Senin, 14 Desember 2026 | 08.00.00',
      );
      expect(WibTime.formatIsoDate(instant), '2026-12-14');
    });

    test('handles midnight rollover between UTC and WIB', () {
      final instant = WibTime.parse('2026-12-14T01:30:00');
      expect(instant, DateTime.utc(2026, 12, 13, 18, 30, 0));
      expect(WibTime.formatIsoDate(instant), '2026-12-14');
      expect(WibTime.formatTime(instant), '01:30');
    });

    test('throws FormatException on invalid input', () {
      expect(() => WibTime.parse('not-a-date'), throwsFormatException);
      expect(() => WibTime.parse('2026-02-30T08:00:00'), throwsFormatException);
    });

    test('formats remaining hours and minutes in Indonesian', () {
      expect(WibTime.formatRemainingHoursMinutes(3600), '1 jam');
      expect(WibTime.formatRemainingHoursMinutes(5400), '1 jam 30 menit');
      expect(WibTime.formatRemainingHoursMinutes(90), '2 menit');
    });
  });

  group('ServerClock', () {
    test('syncs from HTTP Date header and advances monotonically', () {
      var mono = const Duration(seconds: 10);
      final clock = ServerClock(monotonicClock: () => mono);
      expect(clock.isSynced, isFalse);

      clock.syncFromHttpDateHeader('Mon, 14 Dec 2026 01:12:00 GMT');
      expect(clock.isSynced, isTrue);
      expect(clock.now(), DateTime.utc(2026, 12, 14, 1, 12, 0));
      expect(
        WibTime.formatHeaderDateTime(clock.now()),
        'Senin, 14 Desember 2026 | 08.12.00',
      );

      mono += const Duration(seconds: 45);
      expect(clock.now(), DateTime.utc(2026, 12, 14, 1, 12, 45));
      expect(
        WibTime.formatHeaderDateTime(clock.now()),
        'Senin, 14 Desember 2026 | 08.12.45',
      );
    });

    test('ignores malformed HTTP Date header without crashing', () {
      final clock = ServerClock();
      clock.syncFromHttpDateHeader('invalid-header');
      expect(clock.isSynced, isFalse);
    });
  });
}
