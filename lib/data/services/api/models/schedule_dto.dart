import '../../../../utils/wib_time.dart';
import 'json_helpers.dart';

final class ScheduleShiftDto {
  const ScheduleShiftDto({
    required this.shift,
    required this.start,
    required this.end,
  });

  factory ScheduleShiftDto.fromJson(Map<String, dynamic> json) {
    return ScheduleShiftDto(
      shift: JsonHelpers.optionalInt(json, 'shift'),
      start: JsonHelpers.requireWibDateTime(json, 'start'),
      end: JsonHelpers.requireWibDateTime(json, 'end'),
    );
  }

  final int? shift;
  final DateTime start;
  final DateTime end;
}

final class ScheduleDayDto {
  const ScheduleDayDto({
    required this.date,
    required this.source,
    required this.shifts,
  });

  factory ScheduleDayDto.fromJson(Map<String, dynamic> json) {
    return ScheduleDayDto(
      date: JsonHelpers.requireString(json, 'date'),
      source: JsonHelpers.requireString(json, 'source'),
      shifts: JsonHelpers.requireObjectList(
        json,
        'shifts',
        ScheduleShiftDto.fromJson,
      ),
    );
  }

  final String date;
  final String source;
  final List<ScheduleShiftDto> shifts;
}

final class ScheduleResponseDto {
  const ScheduleResponseDto({required this.days});

  factory ScheduleResponseDto.fromJson(Map<String, dynamic> json) {
    return ScheduleResponseDto(
      days: JsonHelpers.requireObjectList(
        json,
        'days',
        ScheduleDayDto.fromJson,
      ),
    );
  }

  final List<ScheduleDayDto> days;
}

final class ScheduleTodayResponseDto {
  const ScheduleTodayResponseDto({
    required this.status,
    required this.openSince,
    required this.lastScan,
    required this.earliestCheckout,
    required this.schedule,
  });

  factory ScheduleTodayResponseDto.fromJson(Map<String, dynamic> json) {
    return ScheduleTodayResponseDto(
      status: JsonHelpers.requireString(json, 'status'),
      openSince: _parseNullableTimestampOrMap(json, 'open_since'),
      lastScan: _parseNullableTimestampOrMap(json, 'last_scan'),
      earliestCheckout: JsonHelpers.optionalWibDateTime(
        json,
        'earliest_checkout',
      ),
      schedule: ScheduleDayDto.fromJson(
        JsonHelpers.requireMap(json, 'schedule'),
      ),
    );
  }

  static DateTime? _parseNullableTimestampOrMap(
    Map<String, dynamic> json,
    String key,
  ) {
    final raw = json[key];
    if (raw == null) return null;
    if (raw is String) return WibTime.parse(raw);
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map.containsKey('scanned_at')) {
        return JsonHelpers.requireWibDateTime(map, 'scanned_at');
      }
      if (map.containsKey('timestamp')) {
        return JsonHelpers.requireWibDateTime(map, 'timestamp');
      }
    }
    throw FormatException('Invalid timestamp field "$key"');
  }

  final String status;
  final DateTime? openSince;
  final DateTime? lastScan;
  final DateTime? earliestCheckout;
  final ScheduleDayDto schedule;
}
