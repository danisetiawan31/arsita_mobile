import 'package:arsita_mobile/data/repositories/location/location_repository_impl.dart';
import 'package:arsita_mobile/data/services/device_signals_service.dart';
import 'package:arsita_mobile/data/services/location_service.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubLocationService extends LocationService {
  _StubLocationService(this.result);

  final Result<LocationAcquisition> result;
  bool openedAppSettings = false;
  bool openedLocationSettings = false;

  @override
  Future<Result<LocationAcquisition>> sampleFreshLocation({
    bool allowPermissionRequest = true,
    Duration? timeoutOverride,
  }) async => result;

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings = true;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings = true;
    return true;
  }
}

class _StubDeviceSignalsService extends DeviceSignalsService {
  _StubDeviceSignalsService(this.result);

  final Result<DeviceSignals> result;

  @override
  Future<Result<DeviceSignals>> readSignals() async => result;
}

void main() {
  group('LocationRepositoryImpl', () {
    test('combines sampled fix and device signals', () async {
      final fix = LocationFix(
        latitude: -6.2,
        longitude: 106.8,
        accuracyMeters: 9.0,
        timestamp: DateTime.utc(2026, 12, 14, 8),
        isMocked: false,
      );
      const signals = DeviceSignals(developerOptions: true, sdkInt: 33);

      final repository = LocationRepositoryImpl(
        locationService: _StubLocationService(
          Result.ok(LocationAcquisition.success(fix)),
        ),
        deviceSignalsService: _StubDeviceSignalsService(
          const Result.ok(signals),
        ),
      );

      final result = await repository.readLocationSample();

      expect(result, isA<Ok<LocationCheckSample>>());
      final sample = (result as Ok<LocationCheckSample>).value;
      expect(sample.fix, fix);
      expect(sample.failureReason, isNull);
      expect(sample.signals, signals);
    });

    test('forwards LocationFailureReason with signals', () async {
      const signals = DeviceSignals(developerOptions: false, sdkInt: 21);
      final repository = LocationRepositoryImpl(
        locationService: _StubLocationService(
          const Result.ok(
            LocationAcquisition.failure(LocationFailureReason.serviceDisabled),
          ),
        ),
        deviceSignalsService: _StubDeviceSignalsService(
          const Result.ok(signals),
        ),
      );

      final result = await repository.readLocationSample();

      final sample = (result as Ok<LocationCheckSample>).value;
      expect(sample.fix, isNull);
      expect(sample.failureReason, LocationFailureReason.serviceDisabled);
      expect(sample.signals, signals);
    });

    test('delegates settings helpers to LocationService', () async {
      final locationService = _StubLocationService(
        const Result.ok(
          LocationAcquisition.failure(LocationFailureReason.timeout),
        ),
      );
      final repository = LocationRepositoryImpl(
        locationService: locationService,
        deviceSignalsService: _StubDeviceSignalsService(
          const Result.ok(DeviceSignals.unknown()),
        ),
      );

      expect(await repository.openAppSettings(), isTrue);
      expect(await repository.openLocationSettings(), isTrue);
      expect(locationService.openedAppSettings, isTrue);
      expect(locationService.openedLocationSettings, isTrue);
    });
  });
}
