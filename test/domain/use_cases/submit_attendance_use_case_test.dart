import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/data/services/api/api_exception.dart';
import 'package:arsita_mobile/domain/models/attendance.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/submit_attendance_use_case.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_attendance_repository.dart';
import '../../../testing/fakes/fake_location_repository.dart';

void main() {
  group('SubmitAttendanceUseCase', () {
    late FakeLocationRepository locationRepo;
    late IntegrityRepository integrityRepo;
    late FakeAttendanceRepository attendanceRepo;
    late Duration monotonicNow;
    late int uuidSeq;
    late SubmitAttendanceUseCase useCase;

    setUp(() {
      monotonicNow = const Duration(seconds: 100);
      uuidSeq = 0;
      locationRepo = FakeLocationRepository();
      integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      attendanceRepo = FakeAttendanceRepository();
      useCase = SubmitAttendanceUseCase(
        checkLocationUseCase: CheckLocationUseCase(
          locationRepository: locationRepo,
          monotonicClock: () => monotonicNow,
        ),
        integrityRepository: integrityRepo,
        attendanceRepository: attendanceRepo,
        monotonicClock: () => monotonicNow,
        uuidGenerator: () => 'scan-uuid-${++uuidSeq}',
      );
    });

    test('runs fresh location check and submits when verdict is ok', () async {
      final result = await useCase.submit(qrToken: 'TOKEN-1');

      expect(locationRepo.readCalls, 1);
      expect(attendanceRepo.submissions.length, 1);
      expect(attendanceRepo.submissions.single.token, 'TOKEN-1');
      expect(attendanceRepo.submissions.single.scanId, 'scan-uuid-1');
      expect(attendanceRepo.submissions.single.provider, 'gps');
      expect(attendanceRepo.submissions.single.isMock, isFalse);
      expect(integrityRepo.status, IntegrityStatus.allowed);

      final outcome = (result as Ok<AttendanceSubmitOutcome>).value;
      expect(outcome, isA<AttendanceSubmitSuccess>());
      expect(
        (outcome as AttendanceSubmitSuccess).result.message,
        'Masuk berhasil',
      );
    });

    test(
      'reuses warm-up sample if received <= 10s ago, takes fresh if > 10s',
      () async {
        locationRepo.setSample(
          LocationCheckSample(
            fix: LocationFix(
              latitude: -6.2,
              longitude: 106.8,
              accuracyMeters: 6.0,
              timestamp: DateTime.utc(2026, 12, 14),
              isMocked: false,
              receivedAtMonotonic: const Duration(seconds: 100),
            ),
            signals: const DeviceSignals.unknown(),
          ),
        );

        final warmUp = await useCase.warmUpLocation();
        expect(warmUp, isNotNull);
        expect(locationRepo.readCalls, 1);

        monotonicNow = const Duration(seconds: 110);
        await useCase.submit(qrToken: 'QR-WITHIN-10S', warmUpVerdict: warmUp);
        expect(locationRepo.readCalls, 1);
        expect(attendanceRepo.submissions.length, 1);

        monotonicNow = const Duration(seconds: 111);
        await useCase.submit(qrToken: 'QR-AFTER-10S', warmUpVerdict: warmUp);
        expect(locationRepo.readCalls, 2);
        expect(attendanceRepo.submissions.length, 2);
      },
    );

    test(
      'fake GPS during warm-up blocks immediately and never submits',
      () async {
        locationRepo.setSample(
          LocationCheckSample(
            fix: LocationFix(
              latitude: -6.2,
              longitude: 106.8,
              accuracyMeters: 5.0,
              timestamp: DateTime.utc(2026, 12, 14),
              isMocked: true,
              receivedAtMonotonic: monotonicNow,
            ),
            signals: const DeviceSignals.unknown(),
          ),
        );

        final warmUp = await useCase.warmUpLocation();
        expect(warmUp, isNull);
        expect(integrityRepo.status, IntegrityStatus.blocked);
        expect(attendanceRepo.submissions, isEmpty);
      },
    );

    test(
      'mocked fix at submit never calls attendance repository and blocks',
      () async {
        locationRepo.setSample(
          LocationCheckSample(
            fix: LocationFix(
              latitude: -6.2,
              longitude: 106.8,
              accuracyMeters: 5.0,
              timestamp: DateTime.now(),
              isMocked: true,
            ),
            signals: const DeviceSignals.unknown(),
          ),
        );

        final result = await useCase.submit(qrToken: 'TOKEN-2');

        expect(locationRepo.readCalls, 1);
        expect(attendanceRepo.submissions, isEmpty);
        expect(integrityRepo.status, IntegrityStatus.blocked);

        final outcome = (result as Ok<AttendanceSubmitOutcome>).value;
        expect(outcome, isA<AttendanceSubmitRejected>());
      },
    );

    test('location off at submit never calls attendance repository', () async {
      locationRepo.setSample(
        const LocationCheckSample(
          failureReason: LocationFailureReason.serviceDisabled,
          signals: DeviceSignals.unknown(),
        ),
      );

      final result = await useCase.submit(qrToken: 'TOKEN-3');

      expect(locationRepo.readCalls, 1);
      expect(attendanceRepo.submissions, isEmpty);
      expect(integrityRepo.status, IntegrityStatus.allowed);

      final outcome = (result as Ok<AttendanceSubmitOutcome>).value;
      expect(outcome, isA<AttendanceSubmitRejected>());
      expect(
        (outcome as AttendanceSubmitRejected).verdict.reason,
        LocationRejectionReason.serviceDisabled,
      );
    });

    test(
      'identical resend within 15s reuses exact scan_id and succeeds',
      () async {
        attendanceRepo.onSubmitScan = (submission, attempt) async {
          if (attempt == 1) {
            monotonicNow += const Duration(seconds: 5);
            return const Result.error(ApiException.timeout());
          }
          return Result.ok(
            ScanResult(
              attendanceId: 9,
              status: 'masuk',
              scannedAt: DateTime.utc(2026, 12, 14, 1, 0),
              autoClosed: false,
              message: 'Masuk berhasil',
            ),
          );
        };

        final result = await useCase.submit(
          qrToken: 'QR-RETRY',
          qrReadAtMonotonic: monotonicNow,
        );

        expect(attendanceRepo.submissions, hasLength(2));
        expect(
          attendanceRepo.submissions[0],
          equals(attendanceRepo.submissions[1]),
        );
        expect(attendanceRepo.submissions[0].scanId, 'scan-uuid-1');

        final outcome = (result as Ok<AttendanceSubmitOutcome>).value;
        expect(outcome, isA<AttendanceSubmitSuccess>());
      },
    );

    test('does not resend after 15s and returns uncertain', () async {
      attendanceRepo.onSubmitScan = (_, _) async {
        monotonicNow += const Duration(seconds: 16);
        return const Result.error(ApiException.timeout());
      };

      final result = await useCase.submit(
        qrToken: 'QR-EXPIRED-RESEND',
        qrReadAtMonotonic: monotonicNow,
      );

      expect(attendanceRepo.submissions, hasLength(1));
      final outcome = (result as Ok<AttendanceSubmitOutcome>).value;
      expect(outcome, isA<AttendanceSubmitUncertain>());
    });

    test('timeout after resend returns uncertain', () async {
      attendanceRepo.onSubmitScan = (_, _) async {
        monotonicNow += const Duration(seconds: 2);
        return const Result.error(ApiException.offline());
      };

      final result = await useCase.submit(
        qrToken: 'QR-STILL-TIMEOUT',
        qrReadAtMonotonic: monotonicNow,
      );

      expect(attendanceRepo.submissions, hasLength(2));
      final outcome = (result as Ok<AttendanceSubmitOutcome>).value;
      expect(outcome, isA<AttendanceSubmitUncertain>());
    });

    test('cancelled before submit never submits', () async {
      var cancelled = false;
      final result = await useCase.submit(
        qrToken: 'QR-CANCEL',
        isCancelled: () => cancelled,
      );
      expect(
        (result as Ok<AttendanceSubmitOutcome>).value,
        isA<AttendanceSubmitSuccess>(),
      );

      cancelled = true;
      final cancelledRes = await useCase.submit(
        qrToken: 'QR-CANCEL-2',
        isCancelled: () => cancelled,
      );
      expect(
        (cancelledRes as Ok<AttendanceSubmitOutcome>).value,
        isA<AttendanceSubmitCancelled>(),
      );
      expect(attendanceRepo.submissions, hasLength(1));
    });
  });
}
