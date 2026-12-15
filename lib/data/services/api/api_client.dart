import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../utils/result.dart';
import '../../../utils/wib_time.dart';
import 'api_exception.dart';

typedef TokenProvider = FutureOr<String?> Function();
typedef DeviceIdProvider = FutureOr<String?> Function();
typedef SessionLostCallback = void Function(ApiException error);

/// HTTP transport over the ARSITA REST API.
///
/// Stateless aside from syncing [ServerClock] from HTTP `Date` headers.
/// Never retries automatically and never logs tokens, PINs, or bodies.
class ApiClient {
  ApiClient({
    required Uri baseUri,
    http.Client? client,
    TokenProvider? tokenProvider,
    DeviceIdProvider? deviceIdProvider,
    SessionLostCallback? onSessionLost,
    ServerClock? serverClock,
    this.timeout = const Duration(seconds: 10),
    this.userAgent = 'ARSITA-Mobile/0.1.0',
  }) : _baseUri = baseUri,
       _client = client ?? http.Client(),
       _ownsClient = client == null,
       _tokenProvider = tokenProvider,
       _deviceIdProvider = deviceIdProvider,
       _onSessionLost = onSessionLost,
       _serverClock = serverClock;

  final Uri _baseUri;
  final http.Client _client;
  final bool _ownsClient;
  final TokenProvider? _tokenProvider;
  final DeviceIdProvider? _deviceIdProvider;
  final SessionLostCallback? _onSessionLost;
  final ServerClock? _serverClock;
  final Duration timeout;
  final String userAgent;

  Future<Result<T>> get<T>(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = true,
    required T Function(Map<String, dynamic> json) fromJson,
  }) {
    return _send(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      authenticated: authenticated,
      fromJson: fromJson,
    );
  }

  Future<Result<T>> post<T>(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
    required T Function(Map<String, dynamic> json) fromJson,
  }) {
    return _send(
      method: 'POST',
      path: path,
      body: body,
      authenticated: authenticated,
      fromJson: fromJson,
    );
  }

  Future<Result<T>> delete<T>(
    String path, {
    bool authenticated = true,
    required T Function(Map<String, dynamic> json) fromJson,
  }) {
    return _send(
      method: 'DELETE',
      path: path,
      authenticated: authenticated,
      fromJson: fromJson,
    );
  }

  Uri _buildUri(String path, Map<String, String>? queryParameters) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final basePath = _baseUri.path == '/' ? '' : _baseUri.path;
    return _baseUri.replace(
      path: '$basePath$normalizedPath',
      queryParameters: (queryParameters == null || queryParameters.isEmpty)
          ? null
          : queryParameters,
    );
  }

  Future<Result<T>> _send<T>({
    required String method,
    required String path,
    Map<String, String>? queryParameters,
    Map<String, dynamic>? body,
    required bool authenticated,
    required T Function(Map<String, dynamic> json) fromJson,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final headers = <String, String>{
      'Accept': 'application/json',
      'User-Agent': userAgent,
    };

    if (authenticated) {
      final token = await _tokenProvider?.call();
      final deviceId = await _deviceIdProvider?.call();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      if (deviceId != null && deviceId.isNotEmpty) {
        headers['X-Device-Id'] = deviceId;
      }
    }

    String? encodedBody;
    if (body != null || method == 'POST') {
      headers['Content-Type'] = 'application/json';
      if (body != null) {
        encodedBody = jsonEncode(body);
      }
    }

    final http.Response response;
    try {
      response = await switch (method) {
        'GET' => _client.get(uri, headers: headers).timeout(timeout),
        'POST' =>
          _client
              .post(uri, headers: headers, body: encodedBody)
              .timeout(timeout),
        'DELETE' => _client.delete(uri, headers: headers).timeout(timeout),
        _ => throw ArgumentError.value(method, 'method'),
      };
    } on TimeoutException {
      return const Result.error(ApiException.timeout());
    } on SocketException {
      return const Result.error(ApiException.offline());
    } on http.ClientException {
      return const Result.error(ApiException.offline());
    } on HandshakeException {
      return const Result.error(ApiException.offline());
    } on Exception {
      return const Result.error(ApiException.offline());
    }

    _serverClock?.syncFromHttpDateHeader(response.headers['date']);

    final Object? decoded;
    try {
      final bodyText = utf8.decode(response.bodyBytes);
      decoded = jsonDecode(bodyText);
    } on FormatException {
      return Result.error(
        ApiException.unreadableResponse(httpStatus: response.statusCode),
      );
    }

    if (decoded is! Map) {
      return Result.error(
        ApiException.unreadableResponse(httpStatus: response.statusCode),
      );
    }
    final jsonMap = Map<String, dynamic>.from(decoded);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return Result.ok(fromJson(jsonMap));
      } on FormatException {
        return Result.error(
          ApiException.unreadableResponse(httpStatus: response.statusCode),
        );
      } on TypeError {
        return Result.error(
          ApiException.unreadableResponse(httpStatus: response.statusCode),
        );
      }
    }

    final code = jsonMap['code'];
    final message = jsonMap['message'];
    final retryAfter = jsonMap['retry_after_seconds'];
    if (code is! String || code.isEmpty || message is! String) {
      return Result.error(
        ApiException.unreadableResponse(httpStatus: response.statusCode),
      );
    }

    final exception = ApiException(
      code: code,
      message: message,
      retryAfterSeconds: retryAfter is int ? retryAfter : null,
      httpStatus: response.statusCode,
    );

    if (authenticated && exception.isSessionLost) {
      _onSessionLost?.call(exception);
    }

    return Result.error(exception);
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
