/// Device integrity signals read from Android system settings.
///
/// Each field is nullable when the value cannot be determined on the device.
final class DeviceSignals {
  const DeviceSignals({
    this.developerOptions,
    this.adbEnabled,
    this.mockLocationSwitch,
    this.sdkInt,
  });

  const DeviceSignals.unknown()
    : developerOptions = null,
      adbEnabled = null,
      mockLocationSwitch = null,
      sdkInt = null;

  final bool? developerOptions;
  final bool? adbEnabled;

  /// Android 5.x (API 21-22) `ALLOW_MOCK_LOCATION` setting; null on API 23+.
  final bool? mockLocationSwitch;

  final int? sdkInt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DeviceSignals &&
            other.developerOptions == developerOptions &&
            other.adbEnabled == adbEnabled &&
            other.mockLocationSwitch == mockLocationSwitch &&
            other.sdkInt == sdkInt;
  }

  @override
  int get hashCode =>
      Object.hash(developerOptions, adbEnabled, mockLocationSwitch, sdkInt);
}
