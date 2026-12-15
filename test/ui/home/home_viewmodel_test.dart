import 'package:arsita_mobile/domain/models/attendance.dart';
import 'package:arsita_mobile/ui/home/view_models/home_viewmodel.dart';
import 'package:arsita_mobile/ui/scan/view_models/scan_viewmodel.dart';
import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_attendance_repository.dart';
import '../../../testing/fakes/fake_profile_repository.dart';
import '../../../testing/fakes/fake_session_repository.dart';

void main() {
  group('HomeViewModel', () {
    late FakeAttendanceRepository attendanceRepo;
    late FakeProfileRepository profileRepo;
    late FakeSessionRepository sessionRepo;
    late ServerClock clock;

    setUp(() {
      attendanceRepo = FakeAttendanceRepository();
      profileRepo = FakeProfileRepository();
      sessionRepo = FakeSessionRepository();
      clock = ServerClock(
        fallbackWallClock: () => DateTime.utc(2026, 12, 14, 2, 0),
      );
    });

    test(
      'computes Jam Masuk, Jam Pulang, and night-shift line from history and open_since',
      () async {
        final openSince = WibTime.parse('2026-12-13T21:30:00');
        attendanceRepo.setToday(
          TodayScheduleStatus(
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
        );
        attendanceRepo.setHistory([
          AttendanceHistoryRecord(
            id: 99,
            scannedAt: openSince,
            status: 'masuk',
            type: 'qr',
            autoClosed: false,
          ),
        ]);

        final vm = HomeViewModel(
          attendanceRepository: attendanceRepo,
          profileRepository: profileRepo,
          sessionRepository: sessionRepo,
          serverClock: clock,
        );
        addTearDown(vm.dispose);

        await vm.load();

        expect(vm.jamMasuk, '21:30');
        expect(vm.jamPulang, isNull);
        expect(vm.nightShiftStartDate, '2026-12-13');
        expect(vm.dailyQuote, isNotNull);
      },
    );

    test(
      'Presensi Lengkap disables button only when 1 shift is sudahPulang',
      () async {
        attendanceRepo.setToday(
          TodayScheduleStatus(
            status: TodayAttendanceStatus.sudahPulang,
            openSince: null,
            lastScan: WibTime.parse('2026-12-14T17:02:00'),
            earliestCheckout: null,
            scheduleDate: '2026-12-14',
            scheduleSource: 'individu',
            shifts: [
              ScheduleShift(
                shift: 1,
                start: WibTime.parse('2026-12-14T08:00:00'),
                end: WibTime.parse('2026-12-14T17:00:00'),
              ),
            ],
          ),
        );

        final vmOneShift = HomeViewModel(
          attendanceRepository: attendanceRepo,
          profileRepository: profileRepo,
          sessionRepository: sessionRepo,
          serverClock: clock,
        );
        addTearDown(vmOneShift.dispose);
        await vmOneShift.load();
        expect(vmOneShift.scanButtonMode, HomeScanButtonMode.complete);

        // Two shifts: stays enabled because the server decides.
        attendanceRepo.setToday(
          TodayScheduleStatus(
            status: TodayAttendanceStatus.sudahPulang,
            openSince: null,
            lastScan: WibTime.parse('2026-12-14T14:00:00'),
            earliestCheckout: null,
            scheduleDate: '2026-12-14',
            scheduleSource: 'divisi',
            shifts: [
              ScheduleShift(
                shift: 1,
                start: WibTime.parse('2026-12-14T07:00:00'),
                end: WibTime.parse('2026-12-14T14:00:00'),
              ),
              ScheduleShift(
                shift: 2,
                start: WibTime.parse('2026-12-14T14:00:00'),
                end: WibTime.parse('2026-12-14T21:00:00'),
              ),
            ],
          ),
        );

        final vmTwoShifts = HomeViewModel(
          attendanceRepository: attendanceRepo,
          profileRepository: profileRepo,
          sessionRepository: sessionRepo,
          serverClock: clock,
        );
        addTearDown(vmTwoShifts.dispose);
        await vmTwoShifts.load();
        expect(vmTwoShifts.scanButtonMode, HomeScanButtonMode.ready);
      },
    );

    test(
      'handleScanOutcome updates button for stopped and cooldown states',
      () async {
        final vm = HomeViewModel(
          attendanceRepository: attendanceRepo,
          profileRepository: profileRepo,
          sessionRepository: sessionRepo,
          serverClock: clock,
        );
        addTearDown(vm.dispose);

        await vm.load();
        expect(vm.scanButtonMode, HomeScanButtonMode.ready);

        await vm.handleScanOutcome(
          const ScanScreenOutcome(kind: ScanReturnKind.stopped),
        );
        expect(vm.scanButtonMode, HomeScanButtonMode.retry);

        await vm.handleScanOutcome(
          const ScanScreenOutcome(
            kind: ScanReturnKind.cooldown,
            message: 'Tunggu',
            cooldownSeconds: 20,
          ),
        );
        expect(vm.scanButtonMode, HomeScanButtonMode.cooldown);
        expect(vm.cooldownSeconds, 20);
      },
    );
  });
}
