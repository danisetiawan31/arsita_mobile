import 'package:arsita_mobile/data/services/device_signals_service.dart';
import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(DeviceSignalsService.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('DeviceSignalsService', () {
    test('parses signals returned by Android method channel', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            expect(call.method, DeviceSignalsService.getDeviceSignalsMethod);
            return <String, dynamic>{
              'developerOptions': true,
              'adbEnabled': false,
              'mockLocationSwitch': null,
              'sdkInt': 33,
            };
          });

      final service = DeviceSignalsService(platform: TargetPlatform.android);
      final result = await service.readSignals();

      expect(result, isA<Ok<DeviceSignals>>());
      expect(
        (result as Ok<DeviceSignals>).value,
        const DeviceSignals(
          developerOptions: true,
          adbEnabled: false,
          mockLocationSwitch: null,
          sdkInt: 33,
        ),
      );
    });

    test('preserves null values when unknown (e.g. API 37+)', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            return <String, dynamic>{
              'developerOptions': null,
              'adbEnabled': null,
              'mockLocationSwitch': null,
              'sdkInt': 37,
            };
          });

      final service = DeviceSignalsService(platform: TargetPlatform.android);
      final result = await service.readSignals();

      expect(
        (result as Ok<DeviceSignals>).value,
        const DeviceSignals(
          developerOptions: null,
          adbEnabled: null,
          mockLocationSwitch: null,
          sdkInt: 37,
        ),
      );
    });

    test('returns unknown signals on MissingPluginException', () async {
      final service = DeviceSignalsService(platform: TargetPlatform.android);
      final result = await service.readSignals();

      expect(
        (result as Ok<DeviceSignals>).value,
        const DeviceSignals.unknown(),
      );
    });

    test('returns unknown signals on non-Android platforms', () async {
      var channelCalled = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            channelCalled = true;
            return null;
          });

      final service = DeviceSignalsService(platform: TargetPlatform.iOS);
      final result = await service.readSignals();

      expect(channelCalled, isFalse);
      expect(
        (result as Ok<DeviceSignals>).value,
        const DeviceSignals.unknown(),
      );
    });
  });
}
