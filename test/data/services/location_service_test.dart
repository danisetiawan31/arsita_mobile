import 'dart:async';

import 'package:arsita_mobile/data/services/location_service.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

class _FakeGeolocatorAdapter implements GeolocatorAdapter {
  bool serviceEnabled = true;
  LocationPermission initialPermission = LocationPermission.whileInUse;
  LocationPermission requestedPermission = LocationPermission.whileInUse;
  LocationAccuracyStatus accuracyStatus = LocationAccuracyStatus.precise;
  StreamController<Position> controller =
      StreamController<Position>.broadcast();
  int requestPermissionCalls = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => initialPermission;

  @override
  Future<LocationPermission> requestPermission() async {
    requestPermissionCalls++;
    return requestedPermission;
  }

  @override
  Future<LocationAccuracyStatus> getLocationAccuracy() async => accuracyStatus;

  @override
  Stream<Position> getPositionStream(LocationSettings locationSettings) =>
      controller.stream;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

Position _makePosition({
  required DateTime timestamp,
  bool isMocked = false,
  double accuracy = 6.0,
}) {
  return Position(
    longitude: 106.827153,
    latitude: -6.175392,
    timestamp: timestamp,
    accuracy: accuracy,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    isMocked: isMocked,
  );
}

void main() {
  const monotonicNow = Duration(seconds: 120);

  group('LocationService', () {
    late _FakeGeolocatorAdapter adapter;
    late LocationService service;

    setUp(() {
      adapter = _FakeGeolocatorAdapter();
      service = LocationService(
        geolocator: adapter,
        monotonicClock: () => monotonicNow,
        platform: TargetPlatform.android,
        samplingWindow: const Duration(milliseconds: 50),
        overallTimeout: const Duration(milliseconds: 120),
        maxSamples: 3,
      );
    });

    tearDown(() async {
      await adapter.controller.close();
    });

    test('fails with serviceDisabled when location services are off', () async {
      adapter.serviceEnabled = false;

      final result = await service.sampleFreshLocation();

      expect(result, isA<Ok<LocationAcquisition>>());
      final outcome = (result as Ok<LocationAcquisition>).value;
      expect(outcome, isA<LocationAcquisitionFailure>());
      expect(
        (outcome as LocationAcquisitionFailure).reason,
        LocationFailureReason.serviceDisabled,
      );
    });

    test('requests permission when denied and fails if still denied', () async {
      adapter.initialPermission = LocationPermission.denied;
      adapter.requestedPermission = LocationPermission.denied;

      final result = await service.sampleFreshLocation();

      expect(adapter.requestPermissionCalls, 1);
      final outcome = (result as Ok<LocationAcquisition>).value;
      expect(
        (outcome as LocationAcquisitionFailure).reason,
        LocationFailureReason.permissionDenied,
      );
    });

    test(
      'does not request permission when allowPermissionRequest is false',
      () async {
        adapter.initialPermission = LocationPermission.denied;

        final result = await service.sampleFreshLocation(
          allowPermissionRequest: false,
        );

        expect(adapter.requestPermissionCalls, 0);
        final outcome = (result as Ok<LocationAcquisition>).value;
        expect(
          (outcome as LocationAcquisitionFailure).reason,
          LocationFailureReason.permissionDenied,
        );
      },
    );

    test('fails with permissionDeniedForever', () async {
      adapter.initialPermission = LocationPermission.deniedForever;

      final result = await service.sampleFreshLocation();

      final outcome = (result as Ok<LocationAcquisition>).value;
      expect(
        (outcome as LocationAcquisitionFailure).reason,
        LocationFailureReason.permissionDeniedForever,
      );
    });

    test('fails with approximateOnly when accuracy is reduced', () async {
      adapter.accuracyStatus = LocationAccuracyStatus.reduced;

      final result = await service.sampleFreshLocation();

      final outcome = (result as Ok<LocationAcquisition>).value;
      expect(
        (outcome as LocationAcquisitionFailure).reason,
        LocationFailureReason.approximateOnly,
      );
    });

    test('collects up to maxSamples fresh fixes', () async {
      final now = DateTime.now();
      final future = service.sampleFreshLocation();
      await Future<void>.delayed(Duration.zero);

      adapter.controller.add(_makePosition(timestamp: now));
      adapter.controller.add(_makePosition(timestamp: now));
      adapter.controller.add(_makePosition(timestamp: now, accuracy: 4.5));

      final result = await future;
      final outcome = (result as Ok<LocationAcquisition>).value;
      expect(outcome, isA<LocationAcquisitionSuccess>());
      final fix = (outcome as LocationAcquisitionSuccess).fix;
      expect(fix.isMocked, isFalse);
      expect(fix.sampleCount, 3);
      expect(fix.accuracyMeters, 4.5);
      expect(fix.receivedAtMonotonic, monotonicNow);
    });

    test('accepts good fix when phone wall clock is 2 minutes ahead', () async {
      final twoMinutesEarlier = DateTime.now().subtract(
        const Duration(minutes: 2),
      );
      final future = service.sampleFreshLocation();
      await Future<void>.delayed(Duration.zero);

      adapter.controller.add(
        _makePosition(timestamp: twoMinutesEarlier, accuracy: 7.0),
      );

      final result = await future;
      final outcome = (result as Ok<LocationAcquisition>).value;
      expect(outcome, isA<LocationAcquisitionSuccess>());
      final fix = (outcome as LocationAcquisitionSuccess).fix;
      expect(fix.isMocked, isFalse);
      expect(fix.accuracyMeters, 7.0);
    });

    test('rejects as mocked if any sample in the window is mocked', () async {
      final now = DateTime.now();
      final future = service.sampleFreshLocation();
      await Future<void>.delayed(Duration.zero);

      adapter.controller.add(_makePosition(timestamp: now, isMocked: false));
      adapter.controller.add(_makePosition(timestamp: now, isMocked: true));

      final result = await future;
      final outcome = (result as Ok<LocationAcquisition>).value;
      expect(outcome, isA<LocationAcquisitionSuccess>());
      final fix = (outcome as LocationAcquisitionSuccess).fix;
      expect(fix.isMocked, isTrue);
      expect(fix.sampleCount, 2);
    });

    test(
      'fails with timeout if no fix arrives within overallTimeout',
      () async {
        final result = await service.sampleFreshLocation();
        final outcome = (result as Ok<LocationAcquisition>).value;
        expect(
          (outcome as LocationAcquisitionFailure).reason,
          LocationFailureReason.timeout,
        );
      },
    );

    test(
      'runs one location session at a time and second caller waits',
      () async {
        final now = DateTime.now();
        var streamSubscriptions = 0;
        adapter.controller = StreamController<Position>.broadcast(
          onListen: () => streamSubscriptions++,
        );

        final firstFuture = service.sampleFreshLocation();
        final secondFuture = service.sampleFreshLocation();
        await Future<void>.delayed(Duration.zero);

        expect(streamSubscriptions, 1);
        adapter.controller.add(_makePosition(timestamp: now, accuracy: 3.5));

        final results = await Future.wait([firstFuture, secondFuture]);
        expect(streamSubscriptions, 1);

        final firstFix =
            ((results[0] as Ok<LocationAcquisition>).value
                    as LocationAcquisitionSuccess)
                .fix;
        final secondFix =
            ((results[1] as Ok<LocationAcquisition>).value
                    as LocationAcquisitionSuccess)
                .fix;
        expect(firstFix, secondFix);
      },
    );
  });
}
