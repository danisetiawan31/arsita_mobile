import 'package:arsita_mobile/data/services/api/models/attendance_dto.dart';
import 'package:arsita_mobile/data/services/api/models/auth_dto.dart';
import 'package:arsita_mobile/data/services/api/models/health_dto.dart';
import 'package:arsita_mobile/data/services/api/models/leave_dto.dart';
import 'package:arsita_mobile/data/services/api/models/location_dto.dart';
import 'package:arsita_mobile/data/services/api/models/profile_dto.dart';
import 'package:arsita_mobile/data/services/api/models/schedule_dto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../testing/fixtures/api_fixtures.dart';

void main() {
  group('API DTOs', () {
    test('parse all contract responses and ignore unknown fields', () {
      final health = HealthResponseDto.fromJson(ApiFixtures.health);
      expect(health.status, 'ok');
      expect(health.writesEnabled, isTrue);

      final ready = ReadyResponseDto.fromJson(ApiFixtures.ready);
      expect(ready.staffSchema.ready, isTrue);

      final login = LoginResponseDto.fromJson(ApiFixtures.login);
      expect(login.token, 'tok-invented-001');
      expect(login.expiresAt, DateTime.utc(2026, 12, 21, 9, 48, 30));

      final session = SessionResponseDto.fromJson(ApiFixtures.session);
      expect(session.karyawanId, 101);

      final statusOk = StatusOkDto.fromJson(ApiFixtures.statusOk);
      expect(statusOk.status, 'ok');

      final me = MeResponseDto.fromJson(ApiFixtures.me);
      expect(me.name, 'Budi Santoso');
      expect(me.division.name, 'Instalasi Gawat Darurat');
      expect(me.device.bound, isTrue);

      final schedule = ScheduleResponseDto.fromJson(ApiFixtures.schedule);
      expect(schedule.days, hasLength(2));
      expect(schedule.days[0].shifts[0].shift, 1);
      expect(schedule.days[1].shifts[0].shift, isNull);

      final today = ScheduleTodayResponseDto.fromJson(
        ApiFixtures.scheduleToday,
      );
      expect(today.status, 'belum');
      expect(today.openSince, isNull);

      final locations = LocationsResponseDto.fromJson(ApiFixtures.locations);
      expect(locations.locations.single.radius, 100.0);

      final scan = AttendanceScanResponseDto.fromJson(ApiFixtures.scanSuccess);
      expect(scan.attendanceId, 5001);
      expect(scan.autoClosed, isFalse);
      expect(scan.retryAfterSeconds, 30);

      final summary = AttendanceSummaryResponseDto.fromJson(
        ApiFixtures.attendanceSummary,
      );
      expect(summary.daysPresent, 1);
      expect(summary.days.single.scheduledEnd, isNotNull);

      final history = AttendanceHistoryResponseDto.fromJson(
        ApiFixtures.attendanceHistory,
      );
      expect(history.records.single.status, 'masuk');
      expect(history.hasMore, isFalse);

      final leaveTypes = LeaveTypesResponseDto.fromJson(ApiFixtures.leaveTypes);
      expect(leaveTypes.types, contains('Tahunan'));

      final leaveList = LeaveListResponseDto.fromJson(ApiFixtures.leaveList);
      expect(leaveList.requests.single.rejectionReason, isNull);

      final leaveSubmit = LeaveSubmitResponseDto.fromJson(
        ApiFixtures.leaveSubmit,
      );
      expect(leaveSubmit.status, 'Menunggu');
    });

    test('missing required field throws FormatException', () {
      expect(
        () => LoginResponseDto.fromJson({'token': 'only-token'}),
        throwsFormatException,
      );
      expect(
        () => MeResponseDto.fromJson({'id': 1, 'name': 'A'}),
        throwsFormatException,
      );
      expect(
        () => AttendanceSummaryDayDto.fromJson({
          'date': '2026-12-14',
          'first_in': '2026-12-14T08:00:00',
        }),
        throwsFormatException,
      );
    });

    test('AttendanceScanRequestDto serializes contract keys', () {
      const req = AttendanceScanRequestDto(
        token: 'qr-raw',
        scanId: 'uuid-1',
        lat: -6.2,
        lng: 106.8,
        accuracy: 8.5,
        provider: 'gps',
        isMock: false,
      );
      expect(req.toJson(), {
        'token': 'qr-raw',
        'scan_id': 'uuid-1',
        'lat': -6.2,
        'lng': 106.8,
        'accuracy': 8.5,
        'provider': 'gps',
        'is_mock': false,
      });
    });
  });
}
