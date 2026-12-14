import '../data/repositories/attendance/attendance_repository.dart';
import '../domain/models/location_fix.dart';
import '../utils/result.dart';

/// In-memory [AttendanceRepository] for demo builds; persists nothing outside memory.
class DemoAttendanceRepository implements AttendanceRepository {
  @override
  Future<Result<String>> submitSimulatedPresence({
    required String qrToken,
    required LocationFix fix,
  }) async {
    return const Result.ok(
      'Presensi simulasi berhasil (tidak tersimpan di server)',
    );
  }
}
