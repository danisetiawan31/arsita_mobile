import 'device_signals.dart';
import 'location_fix.dart';

/// Failure encountered while trying to acquire a fresh precise location fix.
enum LocationFailureReason {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  approximateOnly,
  staleFix,
  timeout,
  unavailable,
}

/// Reason a location integrity check rejected attendance.
enum LocationRejectionReason {
  mockedFix,
  mockLocationSwitchOn,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  approximateOnly,
  staleFix,
  timeout,
  unavailable,
}

/// Raw acquisition output paired with device signals before policy evaluation.
final class LocationCheckSample {
  const LocationCheckSample({
    this.fix,
    this.failureReason,
    required this.signals,
  });

  final LocationFix? fix;
  final LocationFailureReason? failureReason;
  final DeviceSignals signals;
}

/// Outcome of evaluating [LocationCheckSample] against the integrity policy.
sealed class LocationVerdict {
  const LocationVerdict();

  const factory LocationVerdict.ok({
    required LocationFix fix,
    required DeviceSignals signals,
    required String message,
  }) = LocationVerdictOk;

  const factory LocationVerdict.rejected({
    required LocationRejectionReason reason,
    required String message,
    required String guidance,
    LocationFix? fix,
    required DeviceSignals signals,
  }) = LocationVerdictRejected;

  bool get isOk => this is LocationVerdictOk;
  LocationFix? get fix;
  DeviceSignals get signals;
}

/// Accepted location verdict; recorded [signals] may still inform server review.
final class LocationVerdictOk extends LocationVerdict {
  const LocationVerdictOk({
    required this.fix,
    required this.signals,
    required this.message,
  });

  @override
  final LocationFix fix;

  @override
  final DeviceSignals signals;

  final String message;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LocationVerdictOk &&
            other.fix == fix &&
            other.signals == signals &&
            other.message == message;
  }

  @override
  int get hashCode => Object.hash(fix, signals, message);
}

/// Rejected location verdict with non-accusatory Indonesian guidance.
final class LocationVerdictRejected extends LocationVerdict {
  const LocationVerdictRejected({
    required this.reason,
    required this.message,
    required this.guidance,
    this.fix,
    required this.signals,
  });

  final LocationRejectionReason reason;
  final String message;
  final String guidance;

  @override
  final LocationFix? fix;

  @override
  final DeviceSignals signals;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LocationVerdictRejected &&
            other.reason == reason &&
            other.message == message &&
            other.guidance == guidance &&
            other.fix == fix &&
            other.signals == signals;
  }

  @override
  int get hashCode => Object.hash(reason, message, guidance, fix, signals);
}
