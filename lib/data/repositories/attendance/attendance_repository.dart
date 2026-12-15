import '../../../domain/models/attendance.dart';
import '../../../utils/result.dart';

/// Source of truth for attendance status, history, and QR scan submission.
abstract class AttendanceRepository {
  Future<Result<TodayScheduleStatus>> today();

  Future<Result<List<AttendanceHistoryRecord>>> history({
    required String from,
    required String to,
    int page = 1,
    int perPage = 20,
  });

  Future<Result<ScanResult>> submitScan(ScanSubmission submission);
}
