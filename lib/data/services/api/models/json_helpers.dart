import '../../../../utils/wib_time.dart';

/// Strict JSON extraction helpers for API DTOs.
///
/// Missing required fields or wrong types throw [FormatException] rather than
/// falling back to silent defaults. Unknown extra keys in maps are ignored.
abstract final class JsonHelpers {
  static Map<String, dynamic> requireMap(
    Map<String, dynamic> json,
    String key,
  ) {
    final value = json[key];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw FormatException('Missing or invalid object "$key"');
  }

  static String requireString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String) return value;
    throw FormatException('Missing or invalid string "$key"');
  }

  static String? optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('Invalid optional string "$key"');
  }

  static int requireInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    throw FormatException('Missing or invalid int "$key"');
  }

  static int? optionalInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is int) return value;
    throw FormatException('Invalid optional int "$key"');
  }

  static double requireDouble(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is num) return value.toDouble();
    throw FormatException('Missing or invalid number "$key"');
  }

  static bool requireBool(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is bool) return value;
    throw FormatException('Missing or invalid bool "$key"');
  }

  static DateTime requireWibDateTime(Map<String, dynamic> json, String key) {
    final raw = requireString(json, key);
    return WibTime.parse(raw);
  }

  static DateTime? optionalWibDateTime(Map<String, dynamic> json, String key) {
    final raw = optionalString(json, key);
    if (raw == null) return null;
    return WibTime.parse(raw);
  }

  static List<String> requireStringList(Map<String, dynamic> json, String key) {
    final raw = json[key];
    if (raw is! List) {
      throw FormatException('Missing or invalid string list "$key"');
    }
    return raw.map((item) {
      if (item is String) return item;
      throw FormatException('Invalid string item in "$key"');
    }).toList();
  }

  static List<T> requireObjectList<T>(
    Map<String, dynamic> json,
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final raw = json[key];
    if (raw is! List) {
      throw FormatException('Missing or invalid object list "$key"');
    }
    return raw.map((item) {
      if (item is Map<String, dynamic>) return fromJson(item);
      if (item is Map) return fromJson(Map<String, dynamic>.from(item));
      throw FormatException('Invalid object item in "$key"');
    }).toList();
  }
}
