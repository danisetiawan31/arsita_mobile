import '../../../domain/models/attendance.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/models/attendance_dto.dart';
import '../../services/api/models/schedule_dto.dart';
import 'attendance_repository.dart';

/// API-backed [AttendanceRepository] talking to the ARSITA Rust server.
class RemoteAttendanceRepository implements AttendanceRepository {
  RemoteAttendanceRepository({required ApiClient apiClient})
    : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<Result<TodayScheduleStatus>> today() async {
    final result = await _apiClient.get(
      '/v1/schedule/today',
      fromJson: ScheduleTodayResponseDto.fromJson,
    );

    switch (result) {
      case Ok<ScheduleTodayResponseDto>(:final value):
        return Result.ok(
          TodayScheduleStatus(
            status: TodayAttendanceStatus.fromApi(value.status),
            openSince: value.openSince,
            lastScan: value.lastScan,
            earliestCheckout: value.earliestCheckout,
            scheduleDate: value.schedule.date,
            scheduleSource: value.schedule.source,
            shifts: value.schedule.shifts
                .map(
                  (s) =>
                      ScheduleShift(shift: s.shift, start: s.start, end: s.end),
                )
                .toList(),
          ),
        );
      case Error<ScheduleTodayResponseDto>(:final error):
        return Result.error(error);
    }
  }

  @override
  Future<Result<List<AttendanceHistoryRecord>>> history({
    required String from,
    required String to,
    int page = 1,
    int perPage = 20,
  }) async {
    final result = await _apiClient.get(
      '/v1/attendance/history',
      queryParameters: {
        'from': from,
        'to': to,
        'page': '$page',
        'per_page': '$perPage',
      },
      fromJson: AttendanceHistoryResponseDto.fromJson,
    );

    switch (result) {
      case Ok<AttendanceHistoryResponseDto>(:final value):
        return Result.ok(
          value.records
              .map(
                (r) => AttendanceHistoryRecord(
                  id: r.id,
                  scannedAt: r.scannedAt,
                  status: r.status,
                  type: r.type,
                  autoClosed: r.autoClosed,
                ),
              )
              .toList(),
        );
      case Error<AttendanceHistoryResponseDto>(:final error):
        return Result.error(error);
    }
  }

  @override
  Future<Result<ScanResult>> submitScan(ScanSubmission submission) async {
    final dto = AttendanceScanRequestDto(
      token: submission.token,
      scanId: submission.scanId,
      lat: submission.lat,
      lng: submission.lng,
      accuracy: submission.accuracy,
      provider: submission.provider,
      isMock: submission.isMock,
    );

    final result = await _apiClient.post(
      '/v1/attendance/scan',
      body: dto.toJson(),
      fromJson: AttendanceScanResponseDto.fromJson,
    );

    switch (result) {
      case Ok<AttendanceScanResponseDto>(:final value):
        return Result.ok(
          ScanResult(
            attendanceId: value.attendanceId,
            status: value.status,
            scannedAt: value.scannedAt,
            autoClosed: value.autoClosed,
            message: value.message,
            retryAfterSeconds: value.retryAfterSeconds,
          ),
        );
      case Error<AttendanceScanResponseDto>(:final error):
        return Result.error(error);
    }
  }
}
