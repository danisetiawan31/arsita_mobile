import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../config/app_config.dart';
import 'device_signals_service.dart';
import 'secure_store.dart';

/// Resolves the device binding ID sent to the API (`X-Device-Id` and `/v1/login`).
///
/// Uses Android `ANDROID_ID` via the shared `device_signals` [MethodChannel]
/// (decision D1), falling back to a UUID persisted in [SecureStore].
/// Honors `--dart-define=DEVICE_ID` only in non-release builds.
class DeviceIdService {
  DeviceIdService({
    required SecureStore secureStore,
    required AppConfig appConfig,
    MethodChannel? channel,
    TargetPlatform? platform,
    String Function()? uuidGenerator,
  }) : _secureStore = secureStore,
       _appConfig = appConfig,
       _channel =
           channel ?? const MethodChannel(DeviceSignalsService.channelName),
       _platform = platform,
       _uuidGenerator = uuidGenerator ?? (() => const Uuid().v4());

  static const String getAndroidIdMethod = 'getAndroidId';
  static final RegExp _validDeviceIdPattern = RegExp(r'^[\x21-\x7E]{1,100}$');

  final SecureStore _secureStore;
  final AppConfig _appConfig;
  final MethodChannel _channel;
  final TargetPlatform? _platform;
  final String Function() _uuidGenerator;

  String? _cachedDeviceId;

  /// Validates that [value] is 1–100 printable ASCII characters with no spaces.
  static bool isValidDeviceId(String? value) {
    if (value == null) return false;
    return _validDeviceIdPattern.hasMatch(value);
  }

  Future<String> getDeviceId() async {
    final cached = _cachedDeviceId;
    if (cached != null) return cached;

    final override = _appConfig.nonReleaseDeviceIdOverride;
    if (isValidDeviceId(override)) {
      _cachedDeviceId = override!;
      return override;
    }

    final platform = _platform ?? defaultTargetPlatform;
    if (platform == TargetPlatform.android) {
      final androidId = await _readAndroidId();
      if (isValidDeviceId(androidId)) {
        _cachedDeviceId = androidId!;
        return androidId;
      }
    }

    final stored = await _secureStore.readFallbackDeviceId();
    if (isValidDeviceId(stored)) {
      _cachedDeviceId = stored!;
      return stored;
    }

    final generated = _uuidGenerator();
    await _secureStore.writeFallbackDeviceId(generated);
    _cachedDeviceId = generated;
    return generated;
  }

  Future<String?> _readAndroidId() async {
    try {
      final raw = await _channel.invokeMethod<String>(getAndroidIdMethod);
      return raw?.trim();
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on Exception {
      return null;
    }
  }
}
