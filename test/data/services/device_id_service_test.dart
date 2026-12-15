import 'package:arsita_mobile/config/app_config.dart';
import 'package:arsita_mobile/data/services/device_id_service.dart';
import 'package:arsita_mobile/data/services/device_signals_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_secure_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(DeviceSignalsService.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('DeviceIdService', () {
    test('returns ANDROID_ID when valid on Android', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == DeviceIdService.getAndroidIdMethod) {
              return '9774d56d682e549c';
            }
            return null;
          });

      final service = DeviceIdService(
        secureStore: FakeSecureStore(),
        appConfig: const AppConfig(useFakeRepositories: false),
        platform: TargetPlatform.android,
      );

      expect(await service.getDeviceId(), '9774d56d682e549c');
    });

    test(
      'falls back to persisted UUID when ANDROID_ID is empty or invalid',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async => '   ');

        final store = FakeSecureStore();
        var counter = 0;
        final service = DeviceIdService(
          secureStore: store,
          appConfig: const AppConfig(useFakeRepositories: false),
          platform: TargetPlatform.android,
          uuidGenerator: () => 'uuid-fallback-${++counter}',
        );

        final first = await service.getDeviceId();
        expect(first, 'uuid-fallback-1');
        expect(await store.readFallbackDeviceId(), 'uuid-fallback-1');

        final secondService = DeviceIdService(
          secureStore: store,
          appConfig: const AppConfig(useFakeRepositories: false),
          platform: TargetPlatform.android,
          uuidGenerator: () => 'uuid-fallback-2',
        );
        expect(await secondService.getDeviceId(), 'uuid-fallback-1');
      },
    );

    test('uses DEVICE_ID override only in non-release builds', () async {
      final devService = DeviceIdService(
        secureStore: FakeSecureStore(),
        appConfig: const AppConfig(
          useFakeRepositories: false,
          deviceIdOverride: 'TEST-DEV-001',
          isReleaseBuild: false,
        ),
        platform: TargetPlatform.android,
      );
      expect(await devService.getDeviceId(), 'TEST-DEV-001');

      final releaseService = DeviceIdService(
        secureStore: FakeSecureStore(),
        appConfig: const AppConfig(
          useFakeRepositories: false,
          deviceIdOverride: 'TEST-DEV-001',
          isReleaseBuild: true,
        ),
        platform: TargetPlatform.iOS,
        uuidGenerator: () => 'generated-release-uuid',
      );
      expect(await releaseService.getDeviceId(), 'generated-release-uuid');
    });
  });
}
