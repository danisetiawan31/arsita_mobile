import '../../../domain/models/device_signals.dart';
import '../../../domain/models/location_verdict.dart';
import '../../../utils/result.dart';
import '../../services/device_signals_service.dart';
import '../../services/location_service.dart';
import 'location_repository.dart';

/// Device-backed implementation combining [LocationService] and [DeviceSignalsService].
class LocationRepositoryImpl implements LocationRepository {
  LocationRepositoryImpl({
    required LocationService locationService,
    required DeviceSignalsService deviceSignalsService,
  }) : _locationService = locationService,
       _deviceSignalsService = deviceSignalsService;

  final LocationService _locationService;
  final DeviceSignalsService _deviceSignalsService;

  @override
  Future<Result<LocationCheckSample>> readLocationSample({
    bool allowPermissionRequest = true,
    Duration? timeoutOverride,
  }) async {
    final signalsResult = await _deviceSignalsService.readSignals();
    final DeviceSignals signals;
    switch (signalsResult) {
      case Ok<DeviceSignals>(:final value):
        signals = value;
      case Error<DeviceSignals>():
        signals = const DeviceSignals.unknown();
    }

    final locationResult = await _locationService.sampleFreshLocation(
      allowPermissionRequest: allowPermissionRequest,
      timeoutOverride: timeoutOverride,
    );
    switch (locationResult) {
      case Ok<LocationAcquisition>(:final value):
        switch (value) {
          case LocationAcquisitionSuccess(:final fix):
            return Result.ok(LocationCheckSample(fix: fix, signals: signals));
          case LocationAcquisitionFailure(:final reason):
            return Result.ok(
              LocationCheckSample(failureReason: reason, signals: signals),
            );
        }
      case Error<LocationAcquisition>(:final error):
        return Result.error(error);
    }
  }

  @override
  Future<bool> needsPermissionExplanation() =>
      _locationService.needsPermissionExplanation();

  @override
  Future<bool> openAppSettings() => _locationService.openAppSettings();

  @override
  Future<bool> openLocationSettings() =>
      _locationService.openLocationSettings();
}
