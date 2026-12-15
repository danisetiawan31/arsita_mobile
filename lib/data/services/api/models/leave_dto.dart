import 'json_helpers.dart';

final class LeaveTypesResponseDto {
  const LeaveTypesResponseDto({required this.types});

  factory LeaveTypesResponseDto.fromJson(Map<String, dynamic> json) {
    return LeaveTypesResponseDto(
      types: JsonHelpers.requireStringList(json, 'types'),
    );
  }

  final List<String> types;
}

final class LeaveRequestDto {
  const LeaveRequestDto({
    required this.id,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.status,
    required this.rejectionReason,
    required this.createdAt,
  });

  factory LeaveRequestDto.fromJson(Map<String, dynamic> json) {
    return LeaveRequestDto(
      id: JsonHelpers.requireInt(json, 'id'),
      type: JsonHelpers.requireString(json, 'type'),
      startDate: JsonHelpers.requireString(json, 'start_date'),
      endDate: JsonHelpers.requireString(json, 'end_date'),
      reason: JsonHelpers.requireString(json, 'reason'),
      status: JsonHelpers.requireString(json, 'status'),
      rejectionReason: JsonHelpers.optionalString(json, 'rejection_reason'),
      createdAt: JsonHelpers.requireWibDateTime(json, 'created_at'),
    );
  }

  final int id;
  final String type;
  final String startDate;
  final String endDate;
  final String reason;
  final String status;
  final String? rejectionReason;
  final DateTime createdAt;
}

final class LeaveListResponseDto {
  const LeaveListResponseDto({required this.requests});

  factory LeaveListResponseDto.fromJson(Map<String, dynamic> json) {
    return LeaveListResponseDto(
      requests: JsonHelpers.requireObjectList(
        json,
        'requests',
        LeaveRequestDto.fromJson,
      ),
    );
  }

  final List<LeaveRequestDto> requests;
}

final class LeaveSubmitResponseDto {
  const LeaveSubmitResponseDto({required this.id, required this.status});

  factory LeaveSubmitResponseDto.fromJson(Map<String, dynamic> json) {
    return LeaveSubmitResponseDto(
      id: JsonHelpers.requireInt(json, 'id'),
      status: JsonHelpers.requireString(json, 'status'),
    );
  }

  final int id;
  final String status;
}
