import '../../../domain/models/location_verdict.dart';
import '../../../utils/result.dart';

/// Source of truth for reading current location integrity samples and opening settings.
abstract class LocationRepository {
  Future<Result<LocationCheckSample>> readLocationSample({
    bool allowPermissionRequest = true,
    Duration? timeoutOverride,
  });

  Future<bool> needsPermissionExplanation();

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}
