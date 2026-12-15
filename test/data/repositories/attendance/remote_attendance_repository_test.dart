import 'dart:convert';

import 'package:arsita_mobile/data/repositories/attendance/remote_attendance_repository.dart';
import 'package:arsita_mobile/data/services/api/api_client.dart';
import 'package:arsita_mobile/data/services/api/api_exception.dart';
import 'package:arsita_mobile/domain/models/attendance.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../../testing/fixtures/api_fixtures.dart';

void main() {
  final baseUri = Uri.parse('https://api.example.test');

  group('RemoteAttendanceRepository', () {
    test('today() parses /v1/schedule/today', () async {
      final repo = RemoteAttendanceRepository(
        apiClient: ApiClient(
          baseUri: baseUri,
          client: MockClient(
            (_) async =>
                http.Response(jsonEncode(ApiFixtures.scheduleToday), 200),
          ),
        ),
      );

      final result = await repo.today();
      expect(result, isA<Ok<TodayScheduleStatus>>());
      final today = (result as Ok<TodayScheduleStatus>).value;
      expect(today.status, TodayAttendanceStatus.belum);
      expect(today.scheduleDate, '2026-12-14');
      expect(today.shifts, hasLength(1));
    });

    test('history() parses /v1/attendance/history', () async {
      final repo = RemoteAttendanceRepository(
        apiClient: ApiClient(
          baseUri: baseUri,
          client: MockClient(
            (_) async =>
                http.Response(jsonEncode(ApiFixtures.attendanceHistory), 200),
          ),
        ),
      );

      final result = await repo.history(from: '2026-12-13', to: '2026-12-14');
      expect(result, isA<Ok<List<AttendanceHistoryRecord>>>());
      final records = (result as Ok<List<AttendanceHistoryRecord>>).value;
      expect(records.single.status, 'masuk');
      expect(records.single.autoClosed, isFalse);
    });

    test(
      'submitScan() posts exact payload and parses ScanResult or ApiException',
      () async {
        late Map<String, dynamic> sentBody;
        final repo = RemoteAttendanceRepository(
          apiClient: ApiClient(
            baseUri: baseUri,
            client: MockClient((request) async {
              sentBody = jsonDecode(request.body) as Map<String, dynamic>;
              return http.Response(jsonEncode(ApiFixtures.scanSuccess), 200);
            }),
          ),
        );

        const submission = ScanSubmission(
          token: 'RAW-QR-TOKEN',
          scanId: 'uuid-123',
          lat: -6.2,
          lng: 106.8,
          accuracy: 7.5,
          provider: 'gps',
          isMock: false,
        );

        final result = await repo.submitScan(submission);
        expect(result, isA<Ok<ScanResult>>());
        expect(sentBody['token'], 'RAW-QR-TOKEN');
        expect(sentBody['scan_id'], 'uuid-123');
        expect(sentBody['provider'], 'gps');

        final errRepo = RemoteAttendanceRepository(
          apiClient: ApiClient(
            baseUri: baseUri,
            client: MockClient(
              (_) async => http.Response(
                jsonEncode(
                  ApiFixtures.errorBody(
                    code: ApiErrorCode.minWork,
                    message: 'Belum 3 jam',
                    retryAfterSeconds: 4200,
                  ),
                ),
                409,
              ),
            ),
          ),
        );

        final errRes = await errRepo.submitScan(submission);
        expect(errRes, isA<Error<ScanResult>>());
        final err = (errRes as Error<ScanResult>).error as ApiException;
        expect(err.code, ApiErrorCode.minWork);
        expect(err.retryAfterSeconds, 4200);
      },
    );
  });
}
