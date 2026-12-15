import '../data/repositories/attendance/attendance_repository.dart';
import '../domain/models/attendance.dart';
import '../utils/result.dart';
import '../utils/wib_time.dart';

/// In-memory [AttendanceRepository] for demo builds; persists nothing outside memory.
class DemoAttendanceRepository implements AttendanceRepository {
  DemoAttendanceRepository({ServerClock? serverClock})
    : _serverClock = serverClock ?? ServerClock();

  final ServerClock _serverClock;
  final List<AttendanceHistoryRecord> _records = [];
  TodayAttendanceStatus _status = TodayAttendanceStatus.belum;
  DateTime? _openSince;
  DateTime? _lastScan;

  @override
  Future<Result<TodayScheduleStatus>> today() async {
    final now = _serverClock.now();
    final todayIso = WibTime.formatIsoDate(now);
    final wibToday = WibTime.toWibWall(now);
    final start = DateTime.utc(
      wibToday.year,
      wibToday.month,
      wibToday.day,
      8,
      0,
    ).subtract(WibTime.wibOffset);
    final end = DateTime.utc(
      wibToday.year,
      wibToday.month,
      wibToday.day,
      17,
      0,
    ).subtract(WibTime.wibOffset);

    return Result.ok(
      TodayScheduleStatus(
        status: _status,
        openSince: _openSince,
        lastScan: _lastScan,
        earliestCheckout: _openSince?.add(const Duration(hours: 3)),
        scheduleDate: todayIso,
        scheduleSource: 'individu',
        shifts: [ScheduleShift(shift: 1, start: start, end: end)],
      ),
    );
  }

  @override
  Future<Result<List<AttendanceHistoryRecord>>> history({
    required String from,
    required String to,
    int page = 1,
    int perPage = 20,
  }) async {
    if (page > 1) return const Result.ok([]);
    return Result.ok(List<AttendanceHistoryRecord>.unmodifiable(_records));
  }

  @override
  Future<Result<ScanResult>> submitScan(ScanSubmission submission) async {
    final now = _serverClock.now();
    final nextStatus = _status == TodayAttendanceStatus.sudahMasuk
        ? 'pulang'
        : 'masuk';

    if (nextStatus == 'masuk') {
      _status = TodayAttendanceStatus.sudahMasuk;
      _openSince = now;
    } else {
      _status = TodayAttendanceStatus.sudahPulang;
      _openSince = null;
    }
    _lastScan = now;

    final id = _records.length + 1;
    _records.insert(
      0,
      AttendanceHistoryRecord(
        id: id,
        scannedAt: now,
        status: nextStatus,
        type: 'qr',
        autoClosed: false,
      ),
    );

    return Result.ok(
      ScanResult(
        attendanceId: id,
        status: nextStatus,
        scannedAt: now,
        autoClosed: false,
        message: nextStatus == 'masuk'
            ? 'Masuk simulasi berhasil (tidak tersimpan di server)'
            : 'Pulang simulasi berhasil (tidak tersimpan di server)',
        retryAfterSeconds: 30,
      ),
    );
  }
}
