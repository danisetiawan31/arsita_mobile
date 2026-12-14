import '../../../domain/models/location_fix.dart';
import '../../../utils/result.dart';

/// Source of truth for submitting attendance scans.
abstract class AttendanceRepository {
  Future<Result<String>> submitSimulatedPresence({
    required String qrToken,
    required LocationFix fix,
  });
}
