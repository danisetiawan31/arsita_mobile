import 'package:flutter/foundation.dart';

/// Runtime configuration read from `--dart-define` / `--dart-define-from-file`.
@immutable
class AppConfig {
  const AppConfig({
    required this.useFakeRepositories,
    this.apiBaseUrl = '',
    this.deviceIdOverride = '',
    bool? isReleaseBuild,
  }) : _isReleaseBuild = isReleaseBuild;

  /// Creates configuration from Dart compile-time environment defines.
  factory AppConfig.fromEnvironment({bool useFakeRepositories = false}) {
    const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
    const deviceIdOverride = String.fromEnvironment('DEVICE_ID');
    return AppConfig(
      useFakeRepositories: useFakeRepositories,
      apiBaseUrl: apiBaseUrl,
      deviceIdOverride: deviceIdOverride,
    );
  }

  final bool useFakeRepositories;
  final String apiBaseUrl;
  final String deviceIdOverride;
  final bool? _isReleaseBuild;

  bool get isReleaseBuild => _isReleaseBuild ?? kReleaseMode;

  /// Normalized server base URI, or `null` when missing or disallowed.
  Uri? get baseUri {
    final trimmed = apiBaseUrl.trim();
    if (trimmed.isEmpty) return null;
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
      return null;
    }
    final scheme = parsed.scheme.toLowerCase();
    if (isReleaseBuild && scheme != 'https') {
      return null;
    }
    if (scheme != 'https' && scheme != 'http') {
      return null;
    }
    final normalizedPath = parsed.path.endsWith('/') && parsed.path.length > 1
        ? parsed.path.substring(0, parsed.path.length - 1)
        : (parsed.path == '/' ? '' : parsed.path);
    return parsed.replace(path: normalizedPath);
  }

  /// Whether the app has a valid server configuration for its runtime mode.
  bool get hasValidServerUrl => useFakeRepositories || baseUri != null;

  /// Indonesian error message when [hasValidServerUrl] is false.
  String? get configErrorMessage {
    if (useFakeRepositories) return null;
    final trimmed = apiBaseUrl.trim();
    if (trimmed.isEmpty) {
      return 'Alamat server API (API_BASE_URL) belum dikonfigurasi pada build ini.';
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
      return 'Alamat server API tidak valid.';
    }
    final scheme = parsed.scheme.toLowerCase();
    if (isReleaseBuild && scheme != 'https') {
      return 'Build rilis mewajibkan alamat server API menggunakan HTTPS.';
    }
    if (scheme != 'https' && scheme != 'http') {
      return 'Skema alamat server API harus HTTPS atau HTTP.';
    }
    return null;
  }

  /// Device ID override allowed only in non-release builds.
  String? get nonReleaseDeviceIdOverride {
    if (isReleaseBuild) return null;
    final trimmed = deviceIdOverride.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
