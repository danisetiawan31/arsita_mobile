/// Normalized status of today's attendance returned by `/v1/schedule/today`.
enum TodayAttendanceStatus {
  belum,
  sudahMasuk,
  sudahPulang;

  static TodayAttendanceStatus fromApi(String raw) {
    return switch (raw.trim().toLowerCase()) {
      'sudah masuk' => TodayAttendanceStatus.sudahMasuk,
      'sudah pulang' => TodayAttendanceStatus.sudahPulang,
      _ => TodayAttendanceStatus.belum,
    };
  }
}

/// Scheduled shift window for a workday.
final class ScheduleShift {
  const ScheduleShift({
    required this.shift,
    required this.start,
    required this.end,
  });

  final int? shift;
  final DateTime start;
  final DateTime end;
}

/// Today's attendance and schedule summary.
final class TodayScheduleStatus {
  const TodayScheduleStatus({
    required this.status,
    required this.openSince,
    required this.lastScan,
    required this.earliestCheckout,
    required this.scheduleDate,
    required this.scheduleSource,
    required this.shifts,
  });

  final TodayAttendanceStatus status;
  final DateTime? openSince;
  final DateTime? lastScan;
  final DateTime? earliestCheckout;
  final String scheduleDate;
  final String scheduleSource;
  final List<ScheduleShift> shifts;
}

/// Single raw attendance scan entry from `/v1/attendance/history`.
final class AttendanceHistoryRecord {
  const AttendanceHistoryRecord({
    required this.id,
    required this.scannedAt,
    required this.status,
    required this.type,
    required this.autoClosed,
  });

  final int id;
  final DateTime scannedAt;
  final String status;
  final String? type;
  final bool autoClosed;

  bool get isCheckIn => status.trim().toLowerCase() == 'masuk';
  bool get isCheckOut => status.trim().toLowerCase() == 'pulang';
}

/// Immutable request payload for `POST /v1/attendance/scan`.
final class ScanSubmission {
  const ScanSubmission({
    required this.token,
    required this.scanId,
    required this.lat,
    required this.lng,
    required this.accuracy,
    this.provider = 'gps',
    required this.isMock,
  });

  final String token;
  final String scanId;
  final double lat;
  final double lng;
  final double accuracy;
  final String provider;
  final bool isMock;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ScanSubmission &&
            other.token == token &&
            other.scanId == scanId &&
            other.lat == lat &&
            other.lng == lng &&
            other.accuracy == accuracy &&
            other.provider == provider &&
            other.isMock == isMock;
  }

  @override
  int get hashCode =>
      Object.hash(token, scanId, lat, lng, accuracy, provider, isMock);
}

/// Successful response from `POST /v1/attendance/scan`.
final class ScanResult {
  const ScanResult({
    required this.attendanceId,
    required this.status,
    required this.scannedAt,
    required this.autoClosed,
    required this.message,
    this.retryAfterSeconds,
  });

  final int attendanceId;
  final String status;
  final DateTime scannedAt;
  final bool autoClosed;
  final String message;
  final int? retryAfterSeconds;
}
