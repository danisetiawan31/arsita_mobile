import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/domain/use_cases/verify_integrity_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_location_repository.dart';

void main() {
  group('VerifyIntegrityUseCase', () {
    late FakeLocationRepository locationRepository;
    late IntegrityRepository integrityRepository;
    late VerifyIntegrityUseCase useCase;

    setUp(() {
      locationRepository = FakeLocationRepository();
      integrityRepository = IntegrityRepository();
      useCase = VerifyIntegrityUseCase(
        checkLocationUseCase: CheckLocationUseCase(
          locationRepository: locationRepository,
        ),
        locationRepository: locationRepository,
        integrityRepository: integrityRepository,
      );
    });

    test('checkAtLaunch uses 6s timeout and unlocks on valid fix', () async {
      await useCase.checkAtLaunch();

      expect(
        locationRepository.lastTimeoutOverride,
        const Duration(seconds: 6),
      );
      expect(locationRepository.lastAllowPermissionRequest, isTrue);
      expect(integrityRepository.status, IntegrityStatus.allowed);
    });

    test('checkOnResume skips while still checking', () async {
      await useCase.checkOnResume();
      expect(locationRepository.readCalls, 0);
    });

    test(
      'checkOnResume uses allowPermissionRequest=false when allowed',
      () async {
        await useCase.checkAtLaunch();
        locationRepository.setSample(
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

        await useCase.checkOnResume();

        expect(locationRepository.lastAllowPermissionRequest, isFalse);
        expect(integrityRepository.status, IntegrityStatus.blocked);
      },
    );

    test(
      'recheckFromBlocked requests permission and unblocks on valid fix',
      () async {
        integrityRepository.reportVerdict(
          const LocationVerdictRejected(
            reason: LocationRejectionReason.mockedFix,
            message: 'Mocked',
            guidance: 'Matikan',
            signals: DeviceSignals.unknown(),
          ),
        );
        expect(integrityRepository.status, IntegrityStatus.blocked);

        await useCase.recheckFromBlocked();

        expect(locationRepository.lastAllowPermissionRequest, isTrue);
        expect(integrityRepository.isRechecking, isFalse);
        expect(integrityRepository.status, IntegrityStatus.allowed);
      },
    );
  });
}
