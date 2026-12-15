import 'package:uuid/uuid.dart';

import '../../data/repositories/attendance/attendance_repository.dart';
import '../../data/repositories/integrity/integrity_repository.dart';
import '../../data/services/api/api_exception.dart';
import '../../utils/result.dart';
import '../models/attendance.dart';
import '../models/location_verdict.dart';
import 'check_location_use_case.dart';

/// Outcome of attempting to verify location and submit QR attendance.
sealed class AttendanceSubmitOutcome {
  const AttendanceSubmitOutcome();

  const factory AttendanceSubmitOutcome.submitted({
    required ScanResult result,
  }) = AttendanceSubmitSuccess;

  const factory AttendanceSubmitOutcome.rejected({
    required LocationVerdictRejected verdict,
  }) = AttendanceSubmitRejected;

  const factory AttendanceSubmitOutcome.apiError({
    required ApiException error,
  }) = AttendanceSubmitApiError;

  const factory AttendanceSubmitOutcome.uncertain() = AttendanceSubmitUncertain;

  const factory AttendanceSubmitOutcome.cancelled() = AttendanceSubmitCancelled;
}

final class AttendanceSubmitSuccess extends AttendanceSubmitOutcome {
  const AttendanceSubmitSuccess({required this.result});

  final ScanResult result;
}

final class AttendanceSubmitRejected extends AttendanceSubmitOutcome {
  const AttendanceSubmitRejected({required this.verdict});

  final LocationVerdictRejected verdict;
}

final class AttendanceSubmitApiError extends AttendanceSubmitOutcome {
  const AttendanceSubmitApiError({required this.error});

  final ApiException error;
}

final class AttendanceSubmitUncertain extends AttendanceSubmitOutcome {
  const AttendanceSubmitUncertain();
}

final class AttendanceSubmitCancelled extends AttendanceSubmitOutcome {
  const AttendanceSubmitCancelled();
}

/// Coordinates location integrity checks, warm-up sample reuse (<= 10 s),
/// QR attendance submission, and single identical resend within 15 s.
class SubmitAttendanceUseCase {
  SubmitAttendanceUseCase({
    required CheckLocationUseCase checkLocationUseCase,
    required IntegrityRepository integrityRepository,
    required AttendanceRepository attendanceRepository,
    Duration Function()? monotonicClock,
    String Function()? uuidGenerator,
  }) : _checkLocationUseCase = checkLocationUseCase,
       _integrityRepository = integrityRepository,
       _attendanceRepository = attendanceRepository,
       _monotonicClock = monotonicClock ?? defaultMonotonicClock,
       _uuidGenerator = uuidGenerator ?? (() => const Uuid().v4());

  static const Duration maxWarmUpAge = Duration(seconds: 10);
  static const Duration resendWindow = Duration(seconds: 15);

  final CheckLocationUseCase _checkLocationUseCase;
  final IntegrityRepository _integrityRepository;
  final AttendanceRepository _attendanceRepository;
  final Duration Function() _monotonicClock;
  final String Function() _uuidGenerator;

  /// Acquires a location fix when the camera opens and reports to [IntegrityRepository].
  ///
  /// Returns [LocationVerdictOk] when acceptable so the scanner can reuse it
  /// if a QR code is detected within [maxWarmUpAge].
  Future<LocationVerdictOk?> warmUpLocation() async {
    final result = await _checkLocationUseCase(allowPermissionRequest: true);
    switch (result) {
      case Error<LocationVerdict>(:final error):
        _integrityRepository.reportError(error);
        return null;
      case Ok<LocationVerdict>(:final value):
        _integrityRepository.reportVerdict(value);
        return value is LocationVerdictOk ? value : null;
    }
  }

  /// Verifies location (reusing [warmUpVerdict] if received at most 10 s ago)
  /// and submits [qrToken] to [AttendanceRepository].
  Future<Result<AttendanceSubmitOutcome>> submit({
    required String qrToken,
    LocationVerdictOk? warmUpVerdict,
    Duration? qrReadAtMonotonic,
    bool Function()? isCancelled,
  }) async {
    final readAt = qrReadAtMonotonic ?? _monotonicClock();

    if (isCancelled?.call() == true) {
      return const Result.ok(AttendanceSubmitOutcome.cancelled());
    }

    final LocationVerdict? verdict = await _resolveVerdict(
      warmUpVerdict: warmUpVerdict,
      onError: (error) => _integrityRepository.reportError(error),
    );
    if (verdict == null) {
      return Result.error(Exception('Gagal memeriksa lokasi perangkat.'));
    }

    if (isCancelled?.call() == true) {
      return const Result.ok(AttendanceSubmitOutcome.cancelled());
    }

    switch (verdict) {
      case LocationVerdictRejected():
        return Result.ok(AttendanceSubmitOutcome.rejected(verdict: verdict));
      case LocationVerdictOk(:final fix):
        final submission = ScanSubmission(
          token: qrToken,
          scanId: _uuidGenerator(),
          lat: fix.latitude,
          lng: fix.longitude,
          accuracy: fix.accuracyMeters,
          provider: 'gps',
          isMock: fix.isMocked,
        );

        final firstResult = await _attendanceRepository.submitScan(submission);
        switch (firstResult) {
          case Ok<ScanResult>(:final value):
            return Result.ok(AttendanceSubmitOutcome.submitted(result: value));
          case Error<ScanResult>(:final error):
            if (error is ApiException && error.isNetworkFailure) {
              return _handleNetworkFailure(
                submission: submission,
                readAt: readAt,
                isCancelled: isCancelled,
              );
            }
            if (error is ApiException) {
              return Result.ok(AttendanceSubmitOutcome.apiError(error: error));
            }
            return Result.error(error);
        }
    }
  }

  Future<LocationVerdict?> _resolveVerdict({
    required LocationVerdictOk? warmUpVerdict,
    required void Function(Exception error) onError,
  }) async {
    final receivedAt = warmUpVerdict?.fix.receivedAtMonotonic;
    if (warmUpVerdict != null &&
        receivedAt != null &&
        (_monotonicClock() - receivedAt) <= maxWarmUpAge) {
      final reEvaluated = _checkLocationUseCase.evaluate(
        fix: warmUpVerdict.fix,
        signals: warmUpVerdict.signals,
        currentMonotonic: _monotonicClock(),
      );
      _integrityRepository.reportVerdict(reEvaluated);
      return reEvaluated;
    }

    final fresh = await _checkLocationUseCase(allowPermissionRequest: true);
    switch (fresh) {
      case Ok<LocationVerdict>(:final value):
        _integrityRepository.reportVerdict(value);
        return value;
      case Error<LocationVerdict>(:final error):
        onError(error);
        return null;
    }
  }

  Future<Result<AttendanceSubmitOutcome>> _handleNetworkFailure({
    required ScanSubmission submission,
    required Duration readAt,
    required bool Function()? isCancelled,
  }) async {
    if (isCancelled?.call() == true) {
      return const Result.ok(AttendanceSubmitOutcome.cancelled());
    }

    if ((_monotonicClock() - readAt) >= resendWindow) {
      return const Result.ok(AttendanceSubmitOutcome.uncertain());
    }

    final retryResult = await _attendanceRepository.submitScan(submission);
    switch (retryResult) {
      case Ok<ScanResult>(:final value):
        return Result.ok(AttendanceSubmitOutcome.submitted(result: value));
      case Error<ScanResult>(:final error):
        if (error is ApiException && error.isNetworkFailure) {
          return const Result.ok(AttendanceSubmitOutcome.uncertain());
        }
        if (error is ApiException) {
          return Result.ok(AttendanceSubmitOutcome.apiError(error: error));
        }
        return Result.error(error);
    }
  }
}
