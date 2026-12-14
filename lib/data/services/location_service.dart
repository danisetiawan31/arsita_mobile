import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../domain/models/location_fix.dart';
import '../../domain/models/location_verdict.dart';
import '../../domain/use_cases/check_location_use_case.dart';
import '../../utils/result.dart';

/// Result of attempting to sample a fresh, precise location fix.
sealed class LocationAcquisition {
  const LocationAcquisition();

  const factory LocationAcquisition.success(LocationFix fix) =
      LocationAcquisitionSuccess;

  const factory LocationAcquisition.failure(LocationFailureReason reason) =
      LocationAcquisitionFailure;
}

final class LocationAcquisitionSuccess extends LocationAcquisition {
  const LocationAcquisitionSuccess(this.fix);

  final LocationFix fix;
}

final class LocationAcquisitionFailure extends LocationAcquisition {
  const LocationAcquisitionFailure(this.reason);

  final LocationFailureReason reason;
}

/// Platform adapter over `geolocator` static functions so tests can fake GPS.
abstract class GeolocatorAdapter {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<LocationAccuracyStatus> getLocationAccuracy();
  Stream<Position> getPositionStream(LocationSettings locationSettings);
  Future<bool> openAppSettings();
  Future<bool> openLocationSettings();
}

class DefaultGeolocatorAdapter implements GeolocatorAdapter {
  const DefaultGeolocatorAdapter();

  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<LocationAccuracyStatus> getLocationAccuracy() =>
      Geolocator.getLocationAccuracy();

  @override
  Stream<Position> getPositionStream(LocationSettings locationSettings) =>
      Geolocator.getPositionStream(locationSettings: locationSettings);

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

/// Acquires fresh, high-accuracy, multi-sampled location fixes via `geolocator`.
///
/// Serializes acquisition so only one hardware location session runs at a time,
/// never calls `getLastKnownPosition`, and tracks freshness monotonically.
class LocationService {
  LocationService({
    GeolocatorAdapter? geolocator,
    Duration Function()? monotonicClock,
    TargetPlatform? platform,
    this.samplingWindow = const Duration(seconds: 2),
    this.overallTimeout = const Duration(seconds: 15),
    this.maxSamples = 3,
  }) : _geolocator = geolocator ?? const DefaultGeolocatorAdapter(),
       _monotonicClock = monotonicClock ?? defaultMonotonicClock,
       _platform = platform;

  final GeolocatorAdapter _geolocator;
  final Duration Function() _monotonicClock;
  final TargetPlatform? _platform;

  final Duration samplingWindow;
  final Duration overallTimeout;
  final int maxSamples;

  Future<Result<LocationAcquisition>>? _inFlightSession;

  Future<bool> openAppSettings() => _geolocator.openAppSettings();

  Future<bool> openLocationSettings() => _geolocator.openLocationSettings();

  /// True when location services are on and the user hasn't responded to the permission prompt yet.
  Future<bool> needsPermissionExplanation() async {
    try {
      final enabled = await _geolocator.isLocationServiceEnabled();
      if (!enabled) return false;
      final permission = await _geolocator.checkPermission();
      return permission == LocationPermission.denied;
    } on Exception {
      return false;
    }
  }

  Future<Result<LocationAcquisition>> sampleFreshLocation({
    bool allowPermissionRequest = true,
    Duration? timeoutOverride,
  }) {
    final existing = _inFlightSession;
    if (existing != null) {
      return existing;
    }

    final future = _runSession(
      allowPermissionRequest: allowPermissionRequest,
      timeoutOverride: timeoutOverride,
    );
    _inFlightSession = future;
    return future.whenComplete(() {
      if (identical(_inFlightSession, future)) {
        _inFlightSession = null;
      }
    });
  }

  Future<Result<LocationAcquisition>> _runSession({
    required bool allowPermissionRequest,
    Duration? timeoutOverride,
  }) async {
    try {
      final serviceEnabled = await _geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const Result.ok(
          LocationAcquisition.failure(LocationFailureReason.serviceDisabled),
        );
      }

      var permission = await _geolocator.checkPermission();
      if (permission == LocationPermission.denied && allowPermissionRequest) {
        permission = await _geolocator.requestPermission();
      }

      switch (permission) {
        case LocationPermission.denied:
          return const Result.ok(
            LocationAcquisition.failure(LocationFailureReason.permissionDenied),
          );
        case LocationPermission.deniedForever:
          return const Result.ok(
            LocationAcquisition.failure(
              LocationFailureReason.permissionDeniedForever,
            ),
          );
        case LocationPermission.unableToDetermine:
          return const Result.ok(
            LocationAcquisition.failure(LocationFailureReason.unavailable),
          );
        case LocationPermission.whileInUse:
        case LocationPermission.always:
          break;
      }

      final accuracyFailure = await _checkPreciseAccuracy();
      if (accuracyFailure != null) {
        return Result.ok(LocationAcquisition.failure(accuracyFailure));
      }

      final acquisition = await _collectWindowedSamples(
        timeout: timeoutOverride ?? overallTimeout,
      );
      return Result.ok(acquisition);
    } on Exception catch (error) {
      return Result.error(error);
    }
  }

  Future<LocationFailureReason?> _checkPreciseAccuracy() async {
    try {
      final accuracyStatus = await _geolocator.getLocationAccuracy();
      if (accuracyStatus == LocationAccuracyStatus.reduced) {
        return LocationFailureReason.approximateOnly;
      }
      return null;
    } on UnimplementedError {
      return null;
    } on Exception {
      return null;
    }
  }

  LocationSettings _buildLocationSettings() {
    final platform = _platform ?? defaultTargetPlatform;
    if (platform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        intervalDuration: const Duration(milliseconds: 500),
        maxUpdateAge: Duration.zero,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 0,
    );
  }

  Future<LocationAcquisition> _collectWindowedSamples({
    required Duration timeout,
  }) async {
    final completer = Completer<LocationAcquisition>();
    Position? latestFresh;
    Duration? latestReceivedAt;
    var freshCount = 0;

    Timer? overallTimer;
    Timer? windowTimer;
    StreamSubscription<Position>? subscription;

    Future<void> finish(LocationAcquisition outcome) async {
      if (completer.isCompleted) return;
      overallTimer?.cancel();
      windowTimer?.cancel();
      await subscription?.cancel();
      completer.complete(outcome);
    }

    LocationFix toFix(
      Position p, {
      required bool isMocked,
      required int count,
      required Duration receivedAt,
    }) {
      return LocationFix(
        latitude: p.latitude,
        longitude: p.longitude,
        accuracyMeters: p.accuracy,
        timestamp: p.timestamp,
        isMocked: isMocked,
        sampleCount: count,
        receivedAtMonotonic: receivedAt,
      );
    }

    overallTimer = Timer(timeout, () {
      if (latestFresh != null && latestReceivedAt != null) {
        finish(
          LocationAcquisition.success(
            toFix(
              latestFresh!,
              isMocked: false,
              count: freshCount,
              receivedAt: latestReceivedAt!,
            ),
          ),
        );
      } else {
        finish(
          const LocationAcquisition.failure(LocationFailureReason.timeout),
        );
      }
    });

    subscription = _geolocator
        .getPositionStream(_buildLocationSettings())
        .listen(
          (position) {
            if (completer.isCompleted) return;

            final receivedAt = _monotonicClock();

            if (position.isMocked) {
              finish(
                LocationAcquisition.success(
                  toFix(
                    position,
                    isMocked: true,
                    count: freshCount + 1,
                    receivedAt: receivedAt,
                  ),
                ),
              );
              return;
            }

            latestFresh = position;
            latestReceivedAt = receivedAt;
            freshCount++;

            if (freshCount >= maxSamples) {
              finish(
                LocationAcquisition.success(
                  toFix(
                    position,
                    isMocked: false,
                    count: freshCount,
                    receivedAt: receivedAt,
                  ),
                ),
              );
              return;
            }

            windowTimer ??= Timer(samplingWindow, () {
              final current = latestFresh;
              final received = latestReceivedAt;
              if (current != null && received != null) {
                finish(
                  LocationAcquisition.success(
                    toFix(
                      current,
                      isMocked: false,
                      count: freshCount,
                      receivedAt: received,
                    ),
                  ),
                );
              }
            });
          },
          onError: (Object error) {
            if (completer.isCompleted) return;
            if (error is LocationServiceDisabledException) {
              finish(
                const LocationAcquisition.failure(
                  LocationFailureReason.serviceDisabled,
                ),
              );
            } else if (error is PermissionDeniedException) {
              finish(
                const LocationAcquisition.failure(
                  LocationFailureReason.permissionDenied,
                ),
              );
            } else if (error is TimeoutException) {
              if (latestFresh != null && latestReceivedAt != null) {
                finish(
                  LocationAcquisition.success(
                    toFix(
                      latestFresh!,
                      isMocked: false,
                      count: freshCount,
                      receivedAt: latestReceivedAt!,
                    ),
                  ),
                );
              } else {
                finish(
                  const LocationAcquisition.failure(
                    LocationFailureReason.timeout,
                  ),
                );
              }
            } else {
              finish(
                const LocationAcquisition.failure(
                  LocationFailureReason.unavailable,
                ),
              );
            }
          },
          onDone: () {
            if (completer.isCompleted) return;
            if (latestFresh != null && latestReceivedAt != null) {
              finish(
                LocationAcquisition.success(
                  toFix(
                    latestFresh!,
                    isMocked: false,
                    count: freshCount,
                    receivedAt: latestReceivedAt!,
                  ),
                ),
              );
            } else {
              finish(
                const LocationAcquisition.failure(
                  LocationFailureReason.timeout,
                ),
              );
            }
          },
        );

    return completer.future;
  }
}
