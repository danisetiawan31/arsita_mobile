import 'dart:async';

import 'package:arsita_mobile/data/repositories/attendance/attendance_repository.dart';
import 'package:arsita_mobile/domain/models/attendance.dart';
import 'package:arsita_mobile/utils/result.dart';

/// Configurable in-memory fake [AttendanceRepository] for unit and widget tests.
class FakeAttendanceRepository implements AttendanceRepository {
  FakeAttendanceRepository({
    TodayScheduleStatus? initialToday,
    List<AttendanceHistoryRecord>? initialHistory,
  }) : _today =
           initialToday ??
           TodayScheduleStatus(
             status: TodayAttendanceStatus.belum,
             openSince: null,
             lastScan: null,
             earliestCheckout: null,
             scheduleDate: '2026-12-14',
             scheduleSource: 'individu',
             shifts: [
               ScheduleShift(
                 shift: 1,
                 start: DateTime.utc(2026, 12, 14, 1, 0),
                 end: DateTime.utc(2026, 12, 14, 10, 0),
               ),
             ],
           ),
       _history = List.of(initialHistory ?? const []);

  TodayScheduleStatus _today;
  final List<AttendanceHistoryRecord> _history;
  final List<ScanSubmission> submissions = [];

  Result<TodayScheduleStatus>? nextTodayResult;
  Result<List<AttendanceHistoryRecord>>? nextHistoryResult;
  Result<ScanResult>? nextScanResult;
  FutureOr<Result<ScanResult>> Function(ScanSubmission submission, int attempt)?
  onSubmitScan;

  int todayCalls = 0;
  int historyCalls = 0;
  int submitCalls = 0;

  void setToday(TodayScheduleStatus today) {
    _today = today;
  }

  void setHistory(List<AttendanceHistoryRecord> records) {
    _history
      ..clear()
      ..addAll(records);
  }

  @override
  Future<Result<TodayScheduleStatus>> today() async {
    todayCalls++;
    return nextTodayResult ?? Result.ok(_today);
  }

  @override
  Future<Result<List<AttendanceHistoryRecord>>> history({
    required String from,
    required String to,
    int page = 1,
    int perPage = 20,
  }) async {
    historyCalls++;
    if (page > 1) return const Result.ok([]);
    return nextHistoryResult ??
        Result.ok(List<AttendanceHistoryRecord>.unmodifiable(_history));
  }

  @override
  Future<Result<ScanResult>> submitScan(ScanSubmission submission) async {
    submitCalls++;
    submissions.add(submission);
    final handler = onSubmitScan;
    if (handler != null) {
      return handler(submission, submitCalls);
    }
    if (nextScanResult != null) {
      return nextScanResult!;
    }
    final now = DateTime.utc(2026, 12, 14, 1, 2);
    return Result.ok(
      ScanResult(
        attendanceId: submitCalls,
        status: 'masuk',
        scannedAt: now,
        autoClosed: false,
        message: 'Masuk berhasil',
        retryAfterSeconds: 30,
      ),
    );
  }
}
