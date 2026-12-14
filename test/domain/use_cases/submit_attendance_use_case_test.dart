import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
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
    late SubmitAttendanceUseCase useCase;

    setUp(() {
      locationRepo = FakeLocationRepository();
      integrityRepo = IntegrityRepository(
        initialStatus: IntegrityStatus.allowed,
      );
      attendanceRepo = FakeAttendanceRepository();
      useCase = SubmitAttendanceUseCase(
        checkLocationUseCase: CheckLocationUseCase(
          locationRepository: locationRepo,
        ),
        integrityRepository: integrityRepo,
        attendanceRepository: attendanceRepo,
      );
    });

    test('runs fresh location check and submits when verdict is ok', () async {
      final result = await useCase.submit(qrToken: 'TOKEN-1');

      expect(locationRepo.readCalls, 1);
      expect(attendanceRepo.entries.length, 1);
      expect(attendanceRepo.entries.single.qrToken, 'TOKEN-1');
      expect(integrityRepo.status, IntegrityStatus.allowed);

      final outcome = (result as Ok<AttendanceSubmitOutcome>).value;
      expect(outcome, isA<AttendanceSubmitSuccess>());
      expect(
        (outcome as AttendanceSubmitSuccess).message,
        'Presensi simulasi berhasil (tidak tersimpan di server)',
      );
    });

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
        expect(attendanceRepo.entries, isEmpty);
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
      expect(attendanceRepo.entries, isEmpty);
      expect(integrityRepo.status, IntegrityStatus.allowed);

      final outcome = (result as Ok<AttendanceSubmitOutcome>).value;
      expect(outcome, isA<AttendanceSubmitRejected>());
      expect(
        (outcome as AttendanceSubmitRejected).verdict.reason,
        LocationRejectionReason.serviceDisabled,
      );
    });
  });
}
