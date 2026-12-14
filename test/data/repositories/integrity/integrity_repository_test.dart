import 'package:arsita_mobile/data/repositories/integrity/integrity_repository.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final validFix = LocationFix(
    latitude: -6.175392,
    longitude: 106.827153,
    accuracyMeters: 5.0,
    timestamp: DateTime.utc(2026, 12, 14, 8),
    isMocked: false,
  );

  final okVerdict = LocationVerdict.ok(
    fix: validFix,
    signals: const DeviceSignals.unknown(),
    message: 'Lokasi valid.',
  );

  final mockedVerdict = LocationVerdict.rejected(
    reason: LocationRejectionReason.mockedFix,
    message: 'Lokasi tiruan terdeteksi.',
    guidance: 'Matikan Fake GPS.',
    signals: const DeviceSignals.unknown(),
  );

  const mockSwitchVerdict = LocationVerdictRejected(
    reason: LocationRejectionReason.mockLocationSwitchOn,
    message: 'Sakelar lokasi tiruan aktif.',
    guidance: 'Matikan opsi Izinkan lokasi tiruan.',
    signals: DeviceSignals(mockLocationSwitch: true, sdkInt: 21),
  );

  final unverifiedReasons = <LocationRejectionReason>[
    LocationRejectionReason.serviceDisabled,
    LocationRejectionReason.permissionDenied,
    LocationRejectionReason.permissionDeniedForever,
    LocationRejectionReason.approximateOnly,
    LocationRejectionReason.staleFix,
    LocationRejectionReason.timeout,
    LocationRejectionReason.unavailable,
  ];

  group('IntegrityRepository', () {
    for (final initial in [IntegrityStatus.checking, IntegrityStatus.allowed]) {
      test('from $initial: valid fix -> allowed', () {
        final repo = IntegrityRepository(initialStatus: initial);
        repo.reportVerdict(okVerdict);
        expect(repo.status, IntegrityStatus.allowed);
        expect(repo.blockDetail, isNull);
      });

      test('from $initial: mocked fix -> blocked', () {
        final repo = IntegrityRepository(initialStatus: initial);
        repo.reportVerdict(mockedVerdict);
        expect(repo.status, IntegrityStatus.blocked);
        expect(repo.needsAndroid5MockSwitchHint, isFalse);
      });

      test('from $initial: Android 5.x mock switch -> blocked with hint', () {
        final repo = IntegrityRepository(initialStatus: initial);
        repo.reportVerdict(mockSwitchVerdict);
        expect(repo.status, IntegrityStatus.blocked);
        expect(repo.needsAndroid5MockSwitchHint, isTrue);
      });

      for (final reason in unverifiedReasons) {
        test('from $initial: $reason -> allowed (unverified)', () {
          final repo = IntegrityRepository(initialStatus: initial);
          repo.reportVerdict(
            LocationVerdict.rejected(
              reason: reason,
              message: 'Pesan $reason',
              guidance: 'Panduan $reason',
              signals: const DeviceSignals.unknown(),
            ),
          );
          expect(repo.status, IntegrityStatus.allowed);
        });
      }

      test('from $initial: error -> allowed (unverified)', () {
        final repo = IntegrityRepository(initialStatus: initial);
        repo.reportError(Exception('unexpected'));
        expect(repo.status, IntegrityStatus.allowed);
      });
    }

    test('while blocked: valid fix -> unblocked', () {
      final repo = IntegrityRepository(initialStatus: IntegrityStatus.blocked);
      repo.reportVerdict(okVerdict);
      expect(repo.status, IntegrityStatus.allowed);
      expect(repo.blockDetail, isNull);
    });

    test('while blocked: mocked fix -> stays blocked with detail', () {
      final repo = IntegrityRepository(initialStatus: IntegrityStatus.blocked);
      repo.reportVerdict(mockedVerdict);
      expect(repo.status, IntegrityStatus.blocked);
      expect(repo.blockDetail, contains('Fake GPS'));
    });

    test(
      'while blocked: Android 5.x mock switch -> stays blocked with hint',
      () {
        final repo = IntegrityRepository(
          initialStatus: IntegrityStatus.blocked,
        );
        repo.reportVerdict(mockSwitchVerdict);
        expect(repo.status, IntegrityStatus.blocked);
        expect(repo.needsAndroid5MockSwitchHint, isTrue);
        expect(repo.blockDetail, isNotNull);
      },
    );

    for (final reason in unverifiedReasons) {
      test('while blocked: $reason -> stays blocked with explanation', () {
        final repo = IntegrityRepository(
          initialStatus: IntegrityStatus.blocked,
        );
        repo.reportVerdict(
          LocationVerdict.rejected(
            reason: reason,
            message: 'Pesan $reason.',
            guidance: 'Panduan $reason.',
            signals: const DeviceSignals.unknown(),
          ),
        );
        expect(repo.status, IntegrityStatus.blocked);
        expect(repo.blockDetail, contains('Pesan $reason.'));
      });
    }

    test('while blocked: error -> stays blocked with explanation', () {
      final repo = IntegrityRepository(initialStatus: IntegrityStatus.blocked);
      repo.reportError(Exception('unexpected'));
      expect(repo.status, IntegrityStatus.blocked);
      expect(repo.blockDetail, isNotNull);
    });
  });
}
