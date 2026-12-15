import 'json_helpers.dart';

final class LoginResponseDto {
  const LoginResponseDto({required this.token, required this.expiresAt});

  factory LoginResponseDto.fromJson(Map<String, dynamic> json) {
    return LoginResponseDto(
      token: JsonHelpers.requireString(json, 'token'),
      expiresAt: JsonHelpers.requireWibDateTime(json, 'expires_at'),
    );
  }

  final String token;
  final DateTime expiresAt;
}

final class SessionResponseDto {
  const SessionResponseDto({required this.karyawanId, required this.expiresAt});

  factory SessionResponseDto.fromJson(Map<String, dynamic> json) {
    return SessionResponseDto(
      karyawanId: JsonHelpers.requireInt(json, 'karyawan_id'),
      expiresAt: JsonHelpers.requireWibDateTime(json, 'expires_at'),
    );
  }

  final int karyawanId;
  final DateTime expiresAt;
}

final class StatusOkDto {
  const StatusOkDto({required this.status});

  factory StatusOkDto.fromJson(Map<String, dynamic> json) {
    return StatusOkDto(status: JsonHelpers.requireString(json, 'status'));
  }

  final String status;
}
