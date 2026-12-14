/// Immutable representation of a sampled GPS/location fix.
final class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.timestamp,
    required this.isMocked,
    this.sampleCount = 1,
    this.receivedAtMonotonic,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime timestamp;

  /// True if the fix or any sample collected in the sampling window was mocked.
  final bool isMocked;

  /// Number of fresh samples collected during the check window.
  final int sampleCount;

  /// Monotonic device uptime when this fix was received, independent of wall clock.
  final Duration? receivedAtMonotonic;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LocationFix &&
            other.latitude == latitude &&
            other.longitude == longitude &&
            other.accuracyMeters == accuracyMeters &&
            other.timestamp == timestamp &&
            other.isMocked == isMocked &&
            other.sampleCount == sampleCount &&
            other.receivedAtMonotonic == receivedAtMonotonic;
  }

  @override
  int get hashCode => Object.hash(
    latitude,
    longitude,
    accuracyMeters,
    timestamp,
    isMocked,
    sampleCount,
    receivedAtMonotonic,
  );
}
