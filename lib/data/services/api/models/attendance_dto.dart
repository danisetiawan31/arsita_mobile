import 'json_helpers.dart';

final class AttendanceScanRequestDto {
  const AttendanceScanRequestDto({
    required this.token,
    required this.scanId,
    required this.lat,
    required this.lng,
    required this.accuracy,
    required this.provider,
    required this.isMock,
  });

  final String token;
  final String scanId;
  final double lat;
  final double lng;
  final double accuracy;
  final String provider;
  final bool isMock;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'token': token,
      'scan_id': scanId,
      'lat': lat,
      'lng': lng,
      'accuracy': accuracy,
      'provider': provider,
      'is_mock': isMock,
    };
  }
}

final class AttendanceScanResponseDto {
  const AttendanceScanResponseDto({
    required this.attendanceId,
    required this.status,
    required this.scannedAt,
    required this.autoClosed,
    required this.message,
    required this.retryAfterSeconds,
  });

  factory AttendanceScanResponseDto.fromJson(Map<String, dynamic> json) {
    return AttendanceScanResponseDto(
      attendanceId: JsonHelpers.requireInt(json, 'attendance_id'),
      status: JsonHelpers.requireString(json, 'status'),
      scannedAt: JsonHelpers.requireWibDateTime(json, 'scanned_at'),
      autoClosed: JsonHelpers.requireBool(json, 'auto_closed'),
      message: JsonHelpers.requireString(json, 'message'),
      retryAfterSeconds: JsonHelpers.optionalInt(json, 'retry_after_seconds'),
    );
  }

  final int attendanceId;
  final String status;
  final DateTime scannedAt;
  final bool autoClosed;
  final String message;
  final int? retryAfterSeconds;
}

final class AttendanceSummaryDayDto {
  const AttendanceSummaryDayDto({
    required this.date,
    required this.firstIn,
    required this.scheduledEnd,
  });

  factory AttendanceSummaryDayDto.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('scheduled_end')) {
      throw const FormatException('Missing field "scheduled_end"');
    }
    return AttendanceSummaryDayDto(
      date: JsonHelpers.requireString(json, 'date'),
      firstIn: JsonHelpers.requireWibDateTime(json, 'first_in'),
      scheduledEnd: JsonHelpers.optionalWibDateTime(json, 'scheduled_end'),
    );
  }

  final String date;
  final DateTime firstIn;
  final DateTime? scheduledEnd;
}

final class AttendanceSummaryResponseDto {
  const AttendanceSummaryResponseDto({
    required this.days,
    required this.daysPresent,
  });

  factory AttendanceSummaryResponseDto.fromJson(Map<String, dynamic> json) {
    return AttendanceSummaryResponseDto(
      days: JsonHelpers.requireObjectList(
        json,
        'days',
        AttendanceSummaryDayDto.fromJson,
      ),
      daysPresent: JsonHelpers.requireInt(json, 'days_present'),
    );
  }

  final List<AttendanceSummaryDayDto> days;
  final int daysPresent;
}

final class AttendanceHistoryRecordDto {
  const AttendanceHistoryRecordDto({
    required this.id,
    required this.scannedAt,
    required this.status,
    required this.type,
    required this.autoClosed,
  });

  factory AttendanceHistoryRecordDto.fromJson(Map<String, dynamic> json) {
    return AttendanceHistoryRecordDto(
      id: JsonHelpers.requireInt(json, 'id'),
      scannedAt: JsonHelpers.requireWibDateTime(json, 'scanned_at'),
      status: JsonHelpers.requireString(json, 'status'),
      type: JsonHelpers.optionalString(json, 'type'),
      autoClosed: JsonHelpers.requireBool(json, 'auto_closed'),
    );
  }

  final int id;
  final DateTime scannedAt;
  final String status;
  final String? type;
  final bool autoClosed;
}

final class AttendanceHistoryResponseDto {
  const AttendanceHistoryResponseDto({
    required this.records,
    required this.page,
    required this.perPage,
    required this.hasMore,
  });

  factory AttendanceHistoryResponseDto.fromJson(Map<String, dynamic> json) {
    return AttendanceHistoryResponseDto(
      records: JsonHelpers.requireObjectList(
        json,
        'records',
        AttendanceHistoryRecordDto.fromJson,
      ),
      page: JsonHelpers.requireInt(json, 'page'),
      perPage: JsonHelpers.requireInt(json, 'per_page'),
      hasMore: JsonHelpers.requireBool(json, 'has_more'),
    );
  }

  final List<AttendanceHistoryRecordDto> records;
  final int page;
  final int perPage;
  final bool hasMore;
}
