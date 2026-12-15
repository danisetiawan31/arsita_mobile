import 'dart:convert';
import 'dart:io';

import 'package:arsita_mobile/config/app_config.dart';
import 'package:arsita_mobile/data/repositories/session/remote_session_repository.dart';
import 'package:arsita_mobile/data/repositories/session/session_repository.dart';
import 'package:arsita_mobile/data/services/api/api_client.dart';
import 'package:arsita_mobile/data/services/api/api_exception.dart';
import 'package:arsita_mobile/data/services/device_id_service.dart';
import 'package:arsita_mobile/data/services/secure_store.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:arsita_mobile/utils/wib_time.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../../testing/fakes/fake_secure_store.dart';
import '../../../../testing/fixtures/api_fixtures.dart';

void main() {
  final baseUri = Uri.parse('https://api.example.test');

  RemoteSessionRepository createRepo({
    required MockClient mockClient,
    required FakeSecureStore store,
    required ServerClock clock,
  }) {
    final bridge = ApiAuthBridge();
    final apiClient = ApiClient(
      baseUri: baseUri,
      client: mockClient,
      tokenProvider: () => bridge.token,
      deviceIdProvider: () => bridge.deviceId,
      onSessionLost: (err) => bridge.onSessionLost?.call(err),
      serverClock: clock,
    );
    final deviceIdService = DeviceIdService(
      secureStore: store,
      appConfig: const AppConfig(
        useFakeRepositories: false,
        deviceIdOverride: 'DEV-TEST-001',
        isReleaseBuild: false,
      ),
      platform: TargetPlatform.iOS,
    );
    return RemoteSessionRepository(
      apiClient: apiClient,
      secureStore: store,
      deviceIdService: deviceIdService,
      serverClock: clock,
      authBridge: bridge,
    );
  }

  group('RemoteSessionRepository', () {
    test('loginWithPin stores session and enters signedIn state', () async {
      final store = FakeSecureStore();
      final clock = ServerClock(
        fallbackWallClock: () => DateTime.utc(2026, 12, 14, 1, 0),
      );
      final repo = createRepo(
        store: store,
        clock: clock,
        mockClient: MockClient(
          (_) async => http.Response(jsonEncode(ApiFixtures.login), 200),
        ),
      );

      final result = await repo.loginWithPin('123456');
      expect(result, isA<Ok<void>>());
      expect(repo.status, SessionStatus.signedIn);
      expect(repo.token, 'tok-invented-001');
      expect(repo.deviceId, 'DEV-TEST-001');
      expect((await store.readSession())?.token, 'tok-invented-001');
    });

    test(
      'loginWithPin returns ApiException on INVALID_PIN, PIN_LIMIT, DEVICE_MISMATCH',
      () async {
        for (final (statusCode, code) in [
          (401, ApiErrorCode.invalidPin),
          (429, ApiErrorCode.pinLimit),
          (403, ApiErrorCode.deviceMismatch),
        ]) {
          final store = FakeSecureStore();
          final repo = createRepo(
            store: store,
            clock: ServerClock(),
            mockClient: MockClient(
              (_) async => http.Response(
                jsonEncode(
                  ApiFixtures.errorBody(
                    code: code,
                    message: 'Error $code',
                    retryAfterSeconds: code == ApiErrorCode.pinLimit
                        ? 90
                        : null,
                  ),
                ),
                statusCode,
              ),
            ),
          );

          final result = await repo.loginWithPin('000000');
          expect(result, isA<Error<void>>());
          expect(((result as Error).error as ApiException).code, code);
        }
      },
    );

    test(
      'restoreSession signs out when stored token is expired or storage unreadable',
      () async {
        final expiredStore = FakeSecureStore(
          initialSession: StoredSession(
            token: 'old',
            expiresAt: DateTime.utc(2026, 12, 13, 0, 0),
          ),
        );
        final clock = ServerClock(
          fallbackWallClock: () => DateTime.utc(2026, 12, 14, 1, 0),
        );
        final expiredRepo = createRepo(
          store: expiredStore,
          clock: clock,
          mockClient: MockClient(
            (_) async => throw StateError('should not call'),
          ),
        );

        await expiredRepo.restoreSession();
        expect(expiredRepo.status, SessionStatus.signedOut);
        expect(expiredStore.clearCalls, 1);

        final brokenStore = FakeSecureStore(throwOnRead: true);
        final brokenRepo = createRepo(
          store: brokenStore,
          clock: clock,
          mockClient: MockClient(
            (_) async => throw StateError('should not call'),
          ),
        );
        await brokenRepo.restoreSession();
        expect(brokenRepo.status, SessionStatus.signedOut);
      },
    );

    test(
      'restoreSession keeps user signed in with offline notice when offline',
      () async {
        final store = FakeSecureStore(
          initialSession: StoredSession(
            token: 'valid-tok',
            expiresAt: DateTime.utc(2026, 12, 20, 0, 0),
          ),
        );
        final clock = ServerClock(
          fallbackWallClock: () => DateTime.utc(2026, 12, 14, 1, 0),
        );
        final repo = createRepo(
          store: store,
          clock: clock,
          mockClient: MockClient((_) => throw const SocketException('offline')),
        );

        await repo.restoreSession();
        expect(repo.status, SessionStatus.signedIn);
        expect(repo.isOfflineNotice, isTrue);
      },
    );

    test(
      'restoreSession clears session when server returns SESSION_EXPIRED',
      () async {
        final store = FakeSecureStore(
          initialSession: StoredSession(
            token: 'revoked-tok',
            expiresAt: DateTime.utc(2026, 12, 20, 0, 0),
          ),
        );
        final clock = ServerClock(
          fallbackWallClock: () => DateTime.utc(2026, 12, 14, 1, 0),
        );
        final repo = createRepo(
          store: store,
          clock: clock,
          mockClient: MockClient(
            (_) async => http.Response(
              jsonEncode(
                ApiFixtures.errorBody(
                  code: ApiErrorCode.sessionExpired,
                  message: 'Sesi kedaluwarsa',
                ),
              ),
              401,
            ),
          ),
        );

        await repo.restoreSession();
        expect(repo.status, SessionStatus.signedOut);
        expect(repo.sessionLostReason?.code, ApiErrorCode.sessionExpired);
        expect(await store.readSession(), isNull);
      },
    );

    test('logout clears local session even when remote DELETE fails', () async {
      final store = FakeSecureStore();
      final clock = ServerClock(
        fallbackWallClock: () => DateTime.utc(2026, 12, 14, 1, 0),
      );
      final repo = createRepo(
        store: store,
        clock: clock,
        mockClient: MockClient((request) async {
          if (request.url.path == '/v1/login') {
            return http.Response(jsonEncode(ApiFixtures.login), 200);
          }
          throw const SocketException('offline on logout');
        }),
      );

      await repo.loginWithPin('123456');
      expect(repo.status, SessionStatus.signedIn);

      await repo.logout();
      expect(repo.status, SessionStatus.signedOut);
      expect(repo.token, isNull);
      expect(await store.readSession(), isNull);
    });

    test(
      'isExpiringSoon is true only when less than 24 hours remain',
      () async {
        final store = FakeSecureStore(
          initialSession: StoredSession(
            token: 'tok',
            expiresAt: DateTime.utc(2026, 12, 15, 0, 0),
          ),
        );
        final clock = ServerClock(
          fallbackWallClock: () => DateTime.utc(2026, 12, 14, 12, 0),
        );
        final repo = createRepo(
          store: store,
          clock: clock,
          mockClient: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'karyawan_id': 1,
                'expires_at': '2026-12-15T07:00:00',
              }),
              200,
            ),
          ),
        );

        await repo.restoreSession();
        expect(repo.isExpiringSoon, isTrue);
      },
    );
  });
}
