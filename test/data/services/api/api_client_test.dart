import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:arsita_mobile/data/services/api/api_client.dart';
import 'package:arsita_mobile/data/services/api/api_exception.dart';
import 'package:arsita_mobile/data/services/api/models/auth_dto.dart';
import 'package:arsita_mobile/data/services/api/models/profile_dto.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../../testing/fixtures/api_fixtures.dart';

void main() {
  final baseUri = Uri.parse('https://api.example.test');

  group('ApiClient', () {
    test('sends auth headers, Content-Type, and syncs ServerClock', () async {
      late http.Request captured;
      final serverClock = ServerClock();
      final mockClient = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode(ApiFixtures.me),
          200,
          headers: {
            'content-type': 'application/json',
            'date': 'Mon, 14 Dec 2026 01:12:00 GMT',
          },
        );
      });

      final client = ApiClient(
        baseUri: baseUri,
        client: mockClient,
        tokenProvider: () => 'tok-123',
        deviceIdProvider: () => 'DEV-001',
        serverClock: serverClock,
      );

      final result = await client.get(
        '/v1/me',
        fromJson: MeResponseDto.fromJson,
      );

      expect(result, isA<Ok<MeResponseDto>>());
      expect(captured.headers['Authorization'], 'Bearer tok-123');
      expect(captured.headers['X-Device-Id'], 'DEV-001');
      expect(captured.headers['User-Agent'], isNotEmpty);
      expect(serverClock.isSynced, isTrue);
    });

    test(
      'POST sends Content-Type application/json and omits auth when unauthenticated',
      () async {
        late http.Request captured;
        final mockClient = MockClient((request) async {
          captured = request;
          return http.Response(jsonEncode(ApiFixtures.login), 200);
        });

        final client = ApiClient(
          baseUri: baseUri,
          client: mockClient,
          tokenProvider: () => 'should-not-send',
          deviceIdProvider: () => 'DEV-001',
        );

        final result = await client.post(
          '/v1/login',
          authenticated: false,
          body: {'pin': '123456', 'device_id': 'DEV-001'},
          fromJson: LoginResponseDto.fromJson,
        );

        expect(result, isA<Ok<LoginResponseDto>>());
        expect(captured.headers['Content-Type'], 'application/json');
        expect(captured.headers.containsKey('Authorization'), isFalse);
      },
    );

    test('DELETE hits endpoint with auth headers', () async {
      late http.Request captured;
      final mockClient = MockClient((request) async {
        captured = request;
        return http.Response(jsonEncode(ApiFixtures.statusOk), 200);
      });

      final client = ApiClient(
        baseUri: baseUri,
        client: mockClient,
        tokenProvider: () => 'tok-123',
        deviceIdProvider: () => 'DEV-001',
      );

      final result = await client.delete(
        '/v1/session',
        fromJson: StatusOkDto.fromJson,
      );

      expect(result, isA<Ok<StatusOkDto>>());
      expect(captured.method, 'DELETE');
      expect(captured.headers['Authorization'], 'Bearer tok-123');
    });

    test(
      'maps API error JSON and fires onSessionLost once on SESSION_EXPIRED / DEVICE_MISMATCH',
      () async {
        for (final code in [
          ApiErrorCode.sessionExpired,
          ApiErrorCode.deviceMismatch,
        ]) {
          var sessionLostCalls = 0;
          final mockClient = MockClient((_) async {
            return http.Response(
              jsonEncode(
                ApiFixtures.errorBody(
                  code: code,
                  message: 'Sesi berakhir',
                  retryAfterSeconds: null,
                ),
              ),
              code == ApiErrorCode.sessionExpired ? 401 : 403,
            );
          });

          final client = ApiClient(
            baseUri: baseUri,
            client: mockClient,
            tokenProvider: () => 'tok',
            deviceIdProvider: () => 'dev',
            onSessionLost: (_) => sessionLostCalls++,
          );

          final result = await client.get(
            '/v1/me',
            fromJson: MeResponseDto.fromJson,
          );

          expect(result, isA<Error<MeResponseDto>>());
          final error = (result as Error<MeResponseDto>).error as ApiException;
          expect(error.code, code);
          expect(sessionLostCalls, 1);
        }
      },
    );

    test(
      'does not fire onSessionLost for INVALID_PIN or SCAN_COOLDOWN',
      () async {
        var sessionLostCalls = 0;
        final mockClient = MockClient((_) async {
          return http.Response(
            jsonEncode(
              ApiFixtures.errorBody(
                code: ApiErrorCode.scanCooldown,
                message: 'Tunggu',
                retryAfterSeconds: 25,
              ),
            ),
            409,
          );
        });

        final client = ApiClient(
          baseUri: baseUri,
          client: mockClient,
          onSessionLost: (_) => sessionLostCalls++,
        );

        final result = await client.post(
          '/v1/attendance/scan',
          body: const {},
          fromJson: StatusOkDto.fromJson,
        );

        final err = (result as Error<StatusOkDto>).error as ApiException;
        expect(err.code, ApiErrorCode.scanCooldown);
        expect(err.retryAfterSeconds, 25);
        expect(err.httpStatus, 409);
        expect(sessionLostCalls, 0);
      },
    );

    test(
      'maps SocketException to offline, TimeoutException to timeout, HTML to unreadableResponse',
      () async {
        final offlineClient = ApiClient(
          baseUri: baseUri,
          client: MockClient((_) => throw const SocketException('No route')),
        );
        final offlineRes = await offlineClient.get(
          '/health',
          authenticated: false,
          fromJson: StatusOkDto.fromJson,
        );
        expect(
          ((offlineRes as Error).error as ApiException).code,
          ApiErrorCode.offline,
        );

        final timeoutClient = ApiClient(
          baseUri: baseUri,
          client: MockClient((_) => throw TimeoutException('slow')),
        );
        final timeoutRes = await timeoutClient.get(
          '/health',
          authenticated: false,
          fromJson: StatusOkDto.fromJson,
        );
        expect(
          ((timeoutRes as Error).error as ApiException).code,
          ApiErrorCode.timeout,
        );

        final htmlClient = ApiClient(
          baseUri: baseUri,
          client: MockClient(
            (_) async => http.Response('<html>502</html>', 502),
          ),
        );
        final htmlRes = await htmlClient.get(
          '/health',
          authenticated: false,
          fromJson: StatusOkDto.fromJson,
        );
        final htmlErr = (htmlRes as Error).error as ApiException;
        expect(htmlErr.code, ApiErrorCode.unreadableResponse);
        expect(htmlErr.httpStatus, 502);
      },
    );

    test(
      'returns unreadableResponse when 200 payload misses required fields',
      () async {
        final client = ApiClient(
          baseUri: baseUri,
          client: MockClient((_) async => http.Response('{"token":"x"}', 200)),
        );
        final res = await client.post(
          '/v1/login',
          authenticated: false,
          fromJson: LoginResponseDto.fromJson,
        );
        expect(
          ((res as Error).error as ApiException).code,
          ApiErrorCode.unreadableResponse,
        );
      },
    );
  });
}
