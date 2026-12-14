import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_location_repository.dart';

void main() {
  const monotonicNow = Duration(minutes: 5);

  LocationFix makeFix({
    bool isMocked = false,
    Duration monotonicAge = Duration.zero,
    DateTime? timestamp,
  }) {
    return LocationFix(
      latitude: -6.175392,
      longitude: 106.827153,
      accuracyMeters: 10.0,
      timestamp: timestamp ?? DateTime.utc(2026, 12, 14, 8, 0, 0),
      isMocked: isMocked,
      sampleCount: 3,
      receivedAtMonotonic: monotonicNow - monotonicAge,
    );
  }

  group('CheckLocationUseCase.evaluate', () {
    late FakeLocationRepository repository;
    late CheckLocationUseCase useCase;

    setUp(() {
      repository = FakeLocationRepository();
      useCase = CheckLocationUseCase(
        locationRepository: repository,
        monotonicClock: () => monotonicNow,
      );
    });

    test('accepts fresh non-mocked fix with clean signals', () {
      const signals = DeviceSignals(
        developerOptions: false,
        adbEnabled: false,
        mockLocationSwitch: null,
        sdkInt: 33,
      );

      final verdict = useCase.evaluate(fix: makeFix(), signals: signals);

      expect(verdict, isA<LocationVerdictOk>());
      expect(verdict.isOk, isTrue);
      expect(verdict.signals, signals);
    });

    test('accepts fresh fix even when wall clock is 2 minutes ahead', () {
      final twoMinutesBehindWallClock = DateTime.now().subtract(
        const Duration(minutes: 2),
      );
      final verdict = useCase.evaluate(
        fix: makeFix(timestamp: twoMinutesBehindWallClock),
        signals: const DeviceSignals.unknown(),
      );

      expect(verdict, isA<LocationVerdictOk>());
    });

    test('accepts fresh fix when developerOptions and adbEnabled are on', () {
      const signals = DeviceSignals(
        developerOptions: true,
        adbEnabled: true,
        mockLocationSwitch: false,
        sdkInt: 21,
      );

      final verdict = useCase.evaluate(fix: makeFix(), signals: signals);

      expect(verdict, isA<LocationVerdictOk>());
      expect(verdict.signals.developerOptions, isTrue);
      expect(verdict.signals.adbEnabled, isTrue);
    });

    test('rejects mocked fix', () {
      final verdict = useCase.evaluate(
        fix: makeFix(isMocked: true),
        signals: const DeviceSignals.unknown(),
      );

      expect(verdict, isA<LocationVerdictRejected>());
      final rejected = verdict as LocationVerdictRejected;
      expect(rejected.reason, LocationRejectionReason.mockedFix);
      expect(rejected.guidance, contains('Fake GPS'));
    });

    test('rejects when Android 5.x mock location switch is enabled', () {
      final verdict = useCase.evaluate(
        fix: makeFix(),
        signals: const DeviceSignals(
          developerOptions: true,
          adbEnabled: false,
          mockLocationSwitch: true,
          sdkInt: 21,
        ),
      );

      expect(verdict, isA<LocationVerdictRejected>());
      final rejected = verdict as LocationVerdictRejected;
      expect(rejected.reason, LocationRejectionReason.mockLocationSwitchOn);
      expect(rejected.guidance, contains('Izinkan lokasi tiruan'));
    });

    test('accepts fix exactly 30 monotonic seconds old', () {
      final verdict = useCase.evaluate(
        fix: makeFix(monotonicAge: const Duration(seconds: 30)),
        signals: const DeviceSignals.unknown(),
      );

      expect(verdict, isA<LocationVerdictOk>());
    });

    test('rejects fix older than 30 monotonic seconds as stale', () {
      final verdict = useCase.evaluate(
        fix: makeFix(monotonicAge: const Duration(seconds: 31)),
        signals: const DeviceSignals.unknown(),
      );

      expect(verdict, isA<LocationVerdictRejected>());
      expect(
        (verdict as LocationVerdictRejected).reason,
        LocationRejectionReason.staleFix,
      );
    });

    for (final entry in <(LocationFailureReason, LocationRejectionReason)>[
      (
        LocationFailureReason.serviceDisabled,
        LocationRejectionReason.serviceDisabled,
      ),
      (
        LocationFailureReason.permissionDenied,
        LocationRejectionReason.permissionDenied,
      ),
      (
        LocationFailureReason.permissionDeniedForever,
        LocationRejectionReason.permissionDeniedForever,
      ),
      (
        LocationFailureReason.approximateOnly,
        LocationRejectionReason.approximateOnly,
      ),
      (LocationFailureReason.staleFix, LocationRejectionReason.staleFix),
      (LocationFailureReason.timeout, LocationRejectionReason.timeout),
      (LocationFailureReason.unavailable, LocationRejectionReason.unavailable),
    ]) {
      test('maps ${entry.$1} to ${entry.$2}', () {
        const signals = DeviceSignals(developerOptions: true, sdkInt: 33);
        final verdict = useCase.evaluate(
          failureReason: entry.$1,
          signals: signals,
        );

        expect(verdict, isA<LocationVerdictRejected>());
        final rejected = verdict as LocationVerdictRejected;
        expect(rejected.reason, entry.$2);
        expect(rejected.signals, signals);
        expect(rejected.message, isNotEmpty);
        expect(rejected.guidance, isNotEmpty);
      });
    }

    test('rejects as unavailable when both fix and failureReason are null', () {
      final verdict = useCase.evaluate(signals: const DeviceSignals.unknown());

      expect(verdict, isA<LocationVerdictRejected>());
      expect(
        (verdict as LocationVerdictRejected).reason,
        LocationRejectionReason.unavailable,
      );
    });
  });

  group('CheckLocationUseCase.call', () {
    test(
      'reads sample from repository and returns evaluated verdict',
      () async {
        final repository = FakeLocationRepository();
        repository.setSample(
          LocationCheckSample(
            fix: makeFix(),
            signals: const DeviceSignals(developerOptions: true, sdkInt: 33),
          ),
        );
        final useCase = CheckLocationUseCase(
          locationRepository: repository,
          monotonicClock: () => monotonicNow,
        );

        final result = await useCase(allowPermissionRequest: false);

        expect(result, isA<Ok<LocationVerdict>>());
        final verdict = (result as Ok<LocationVerdict>).value;
        expect(verdict.isOk, isTrue);
        expect(repository.readCalls, 1);
        expect(repository.lastAllowPermissionRequest, isFalse);
      },
    );

    test('propagates repository error', () async {
      final repository = FakeLocationRepository();
      final exception = Exception('gagal membaca');
      repository.setError(exception);
      final useCase = CheckLocationUseCase(locationRepository: repository);

      final result = await useCase();

      expect(result, isA<Error<LocationVerdict>>());
      expect((result as Error<LocationVerdict>).error, exception);
    });
  });
}
