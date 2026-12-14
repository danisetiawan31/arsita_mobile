import 'package:arsita_mobile/data/repositories/location/location_repository.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/utils/result.dart';

/// Configurable fake [LocationRepository] for tests and offline development.
class FakeLocationRepository implements LocationRepository {
  FakeLocationRepository({
    Result<LocationCheckSample>? sampleResult,
    this.requiresPermissionExplanation = false,
  }) : _sampleResult = sampleResult;

  Result<LocationCheckSample>? _sampleResult;
  bool requiresPermissionExplanation;
  int readCalls = 0;
  bool? lastAllowPermissionRequest;
  Duration? lastTimeoutOverride;
  int openAppSettingsCalls = 0;
  int openLocationSettingsCalls = 0;

  void setSample(LocationCheckSample sample) {
    _sampleResult = Result.ok(sample);
  }

  void setError(Exception error) {
    _sampleResult = Result.error(error);
  }

  @override
  Future<Result<LocationCheckSample>> readLocationSample({
    bool allowPermissionRequest = true,
    Duration? timeoutOverride,
  }) async {
    readCalls++;
    lastAllowPermissionRequest = allowPermissionRequest;
    lastTimeoutOverride = timeoutOverride;
    if (_sampleResult != null) {
      return _sampleResult!;
    }
    return Result.ok(
      LocationCheckSample(
        fix: LocationFix(
          latitude: -6.175392,
          longitude: 106.827153,
          accuracyMeters: 8.5,
          timestamp: DateTime.now(),
          isMocked: false,
          sampleCount: 3,
        ),
        signals: const DeviceSignals(
          developerOptions: false,
          adbEnabled: false,
          mockLocationSwitch: null,
          sdkInt: 33,
        ),
      ),
    );
  }

  @override
  Future<bool> needsPermissionExplanation() async =>
      requiresPermissionExplanation;

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }
}
