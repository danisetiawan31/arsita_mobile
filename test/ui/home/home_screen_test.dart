import 'package:arsita_mobile/config/app_config.dart';
import 'package:arsita_mobile/config/app_foreground_notifier.dart';
import 'package:arsita_mobile/data/repositories/attendance/attendance_repository.dart';
import 'package:arsita_mobile/data/repositories/profile/profile_repository.dart';
import 'package:arsita_mobile/data/repositories/session/session_repository.dart';
import 'package:arsita_mobile/domain/models/attendance.dart';
import 'package:arsita_mobile/ui/core/themes/app_theme.dart';
import 'package:arsita_mobile/ui/home/view_models/home_viewmodel.dart';
import 'package:arsita_mobile/ui/home/widgets/home_screen.dart';
import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../testing/fakes/fake_attendance_repository.dart';
import '../../../testing/fakes/fake_profile_repository.dart';
import '../../../testing/fakes/fake_session_repository.dart';

Widget _buildHomeTestWidget({
  required FakeAttendanceRepository attendanceRepo,
  required FakeProfileRepository profileRepo,
  required FakeSessionRepository sessionRepo,
  required ServerClock clock,
  AppForegroundNotifier? foregroundNotifier,
}) {
  return MultiProvider(
    providers: [
      Provider<AppConfig>.value(
        value: const AppConfig(useFakeRepositories: true),
      ),
      ChangeNotifierProvider<AppForegroundNotifier>.value(
        value: foregroundNotifier ?? AppForegroundNotifier(),
      ),
      ChangeNotifierProvider<ServerClock>.value(value: clock),
      ChangeNotifierProvider<SessionRepository>.value(value: sessionRepo),
      ChangeNotifierProvider<ProfileRepository>.value(value: profileRepo),
      Provider<AttendanceRepository>.value(value: attendanceRepo),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: HomeScreen(
        viewModel: HomeViewModel(
          attendanceRepository: attendanceRepo,
          profileRepository: profileRepo,
          sessionRepository: sessionRepo,
          serverClock: clock,
        ),
      ),
    ),
  );
}

void main() {
  group('HomeScreen', () {
    testWidgets(
      'renders Jam Masuk/Pulang tiles, night-shift line, and quote without overflow at 320x568 with 1.3x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final openSince = WibTime.parse('2026-12-13T21:30:00');
        final attendanceRepo = FakeAttendanceRepository(
          initialToday: TodayScheduleStatus(
            status: TodayAttendanceStatus.sudahMasuk,
            openSince: openSince,
            lastScan: openSince,
            earliestCheckout: openSince.add(const Duration(hours: 3)),
            scheduleDate: '2026-12-14',
            scheduleSource: 'divisi',
            shifts: [
              ScheduleShift(
                shift: 3,
                start: openSince,
                end: WibTime.parse('2026-12-14T07:30:00'),
              ),
            ],
          ),
          initialHistory: [
            AttendanceHistoryRecord(
              id: 1,
              scannedAt: openSince,
              status: 'masuk',
              type: 'qr',
              autoClosed: false,
            ),
          ],
        );
        final profileRepo = FakeProfileRepository();
        final sessionRepo = FakeSessionRepository(isExpiringSoon: true);
        final clock = ServerClock(
          fallbackWallClock: () => DateTime.utc(2026, 12, 14, 1, 0),
        );

        await tester.pumpWidget(
          _buildHomeTestWidget(
            attendanceRepo: attendanceRepo,
            profileRepo: profileRepo,
            sessionRepo: sessionRepo,
            clock: clock,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mulai Scan'), findsOneWidget);
        expect(find.text('21:30'), findsOneWidget);
        expect(find.text('Belum presensi'), findsOneWidget);
        expect(find.text('Shift malam dari 2026-12-13'), findsOneWidget);
        expect(find.textContaining('Selamat pagi'), findsOneWidget);
        expect(find.textContaining('kurang dari 24 jam'), findsOneWidget);
      },
    );

    testWidgets('refreshes on resume via AppForegroundNotifier', (
      tester,
    ) async {
      final foreground = AppForegroundNotifier();
      final attendanceRepo = FakeAttendanceRepository();
      final profileRepo = FakeProfileRepository();
      final sessionRepo = FakeSessionRepository();
      final clock = ServerClock(
        fallbackWallClock: () => DateTime.utc(2026, 12, 14, 1, 0),
      );

      await tester.pumpWidget(
        _buildHomeTestWidget(
          attendanceRepo: attendanceRepo,
          profileRepo: profileRepo,
          sessionRepo: sessionRepo,
          clock: clock,
          foregroundNotifier: foreground,
        ),
      );
      await tester.pumpAndSettle();
      expect(attendanceRepo.todayCalls, 1);

      foreground.value = false;
      foreground.value = true;
      await tester.pumpAndSettle();
      expect(attendanceRepo.todayCalls, 2);
    });
  });
}
