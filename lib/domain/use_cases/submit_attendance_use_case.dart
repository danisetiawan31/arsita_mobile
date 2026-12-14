import '../../data/repositories/attendance/attendance_repository.dart';
import '../../data/repositories/integrity/integrity_repository.dart';
import '../../utils/result.dart';
import '../models/location_verdict.dart';
import 'check_location_use_case.dart';

/// Outcome of attempting to verify location and submit simulated attendance.
sealed class AttendanceSubmitOutcome {
  const AttendanceSubmitOutcome();

  const factory AttendanceSubmitOutcome.submitted({required String message}) =
      AttendanceSubmitSuccess;

  const factory AttendanceSubmitOutcome.rejected({
    required LocationVerdictRejected verdict,
  }) = AttendanceSubmitRejected;
}

final class AttendanceSubmitSuccess extends AttendanceSubmitOutcome {
  const AttendanceSubmitSuccess({required this.message});

  final String message;
}

final class AttendanceSubmitRejected extends AttendanceSubmitOutcome {
  const AttendanceSubmitRejected({required this.verdict});

  final LocationVerdictRejected verdict;
}

/// Performs a fresh location check at submit, updates [IntegrityRepository],
/// and submits to [AttendanceRepository] only when the verdict is ok.
class SubmitAttendanceUseCase {
  SubmitAttendanceUseCase({
    required CheckLocationUseCase checkLocationUseCase,
    required IntegrityRepository integrityRepository,
    required AttendanceRepository attendanceRepository,
  }) : _checkLocationUseCase = checkLocationUseCase,
       _integrityRepository = integrityRepository,
       _attendanceRepository = attendanceRepository;

  final CheckLocationUseCase _checkLocationUseCase;
  final IntegrityRepository _integrityRepository;
  final AttendanceRepository _attendanceRepository;

  Future<Result<AttendanceSubmitOutcome>> submit({
    required String qrToken,
  }) async {
    final locationResult = await _checkLocationUseCase(
      allowPermissionRequest: true,
    );

    switch (locationResult) {
      case Error<LocationVerdict>(:final error):
        _integrityRepository.reportError(error);
        return Result.error(error);
      case Ok<LocationVerdict>(:final value):
        _integrityRepository.reportVerdict(value);
        switch (value) {
          case LocationVerdictRejected():
            return Result.ok(AttendanceSubmitOutcome.rejected(verdict: value));
          case LocationVerdictOk(:final fix):
            final submitResult = await _attendanceRepository
                .submitSimulatedPresence(qrToken: qrToken, fix: fix);
            switch (submitResult) {
              case Ok<String>(:final value):
                return Result.ok(
                  AttendanceSubmitOutcome.submitted(message: value),
                );
              case Error<String>(:final error):
                return Result.error(error);
            }
        }
    }
  }
}
