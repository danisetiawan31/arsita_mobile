import 'package:arsita_mobile/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig', () {
    test('allows missing URL in fake demo mode', () {
      const config = AppConfig(useFakeRepositories: true);
      expect(config.hasValidServerUrl, isTrue);
      expect(config.configErrorMessage, isNull);
    });

    test('rejects empty URL in remote mode', () {
      const config = AppConfig(useFakeRepositories: false, apiBaseUrl: '');
      expect(config.hasValidServerUrl, isFalse);
      expect(config.baseUri, isNull);
      expect(config.configErrorMessage, isNotNull);
    });

    test('allows HTTP in non-release build and strips trailing slash', () {
      const config = AppConfig(
        useFakeRepositories: false,
        apiBaseUrl: 'http://example.test:3000/',
        isReleaseBuild: false,
      );
      expect(config.hasValidServerUrl, isTrue);
      expect(config.baseUri.toString(), 'http://example.test:3000');
    });

    test('refuses non-HTTPS URL in release build', () {
      const config = AppConfig(
        useFakeRepositories: false,
        apiBaseUrl: 'http://example.test:3000',
        isReleaseBuild: true,
      );
      expect(config.hasValidServerUrl, isFalse);
      expect(config.baseUri, isNull);
      expect(config.configErrorMessage, contains('HTTPS'));
    });

    test('accepts HTTPS URL in release build', () {
      const config = AppConfig(
        useFakeRepositories: false,
        apiBaseUrl: 'https://arsita.example.test/api/',
        isReleaseBuild: true,
      );
      expect(config.hasValidServerUrl, isTrue);
      expect(config.baseUri.toString(), 'https://arsita.example.test/api');
    });

    test('deviceIdOverride only applies in non-release builds', () {
      const devConfig = AppConfig(
        useFakeRepositories: false,
        deviceIdOverride: 'DEV-OVERRIDE',
        isReleaseBuild: false,
      );
      const releaseConfig = AppConfig(
        useFakeRepositories: false,
        deviceIdOverride: 'DEV-OVERRIDE',
        isReleaseBuild: true,
      );

      expect(devConfig.nonReleaseDeviceIdOverride, 'DEV-OVERRIDE');
      expect(releaseConfig.nonReleaseDeviceIdOverride, isNull);
    });
  });
}
