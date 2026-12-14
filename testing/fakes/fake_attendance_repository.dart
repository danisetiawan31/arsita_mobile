import 'package:arsita_mobile/data/repositories/attendance/attendance_repository.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/utils/result.dart';

class SimulatedAttendanceEntry {
  const SimulatedAttendanceEntry({required this.qrToken, required this.fix});

  final String qrToken;
  final LocationFix fix;
}

/// In-memory fake [AttendanceRepository] for Phase 1c simulation; persists nothing.
class FakeAttendanceRepository implements AttendanceRepository {
  final List<SimulatedAttendanceEntry> entries = [];

  @override
  Future<Result<String>> submitSimulatedPresence({
    required String qrToken,
    required LocationFix fix,
  }) async {
    entries.add(SimulatedAttendanceEntry(qrToken: qrToken, fix: fix));
    return const Result.ok(
      'Presensi simulasi berhasil (tidak tersimpan di server)',
    );
  }
}
