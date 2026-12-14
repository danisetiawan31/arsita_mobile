import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/models/device_signals.dart';
import '../../utils/result.dart';

/// Reads Android device integrity signals over a read-only [MethodChannel].
class DeviceSignalsService {
  DeviceSignalsService({MethodChannel? channel, TargetPlatform? platform})
    : _channel = channel ?? const MethodChannel(channelName),
      _platform = platform;

  static const String channelName = 'net.rsupdrsitanala.arsita/device_signals';
  static const String getDeviceSignalsMethod = 'getDeviceSignals';

  final MethodChannel _channel;
  final TargetPlatform? _platform;

  Future<Result<DeviceSignals>> readSignals() async {
    final platform = _platform ?? defaultTargetPlatform;
    if (platform != TargetPlatform.android) {
      return const Result.ok(DeviceSignals.unknown());
    }

    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        getDeviceSignalsMethod,
      );
      if (raw == null) {
        return const Result.ok(DeviceSignals.unknown());
      }
      return Result.ok(
        DeviceSignals(
          developerOptions: raw['developerOptions'] as bool?,
          adbEnabled: raw['adbEnabled'] as bool?,
          mockLocationSwitch: raw['mockLocationSwitch'] as bool?,
          sdkInt: raw['sdkInt'] as int?,
        ),
      );
    } on MissingPluginException {
      return const Result.ok(DeviceSignals.unknown());
    } on PlatformException {
      return const Result.ok(DeviceSignals.unknown());
    } on Exception catch (error) {
      return Result.error(error);
    }
  }
}
