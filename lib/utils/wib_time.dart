import 'dart:io' show HttpDate;

import 'package:flutter/foundation.dart';

import '../domain/use_cases/check_location_use_case.dart';

/// Utilities for parsing and formatting server timestamps in WIB (UTC+7).
///
/// Server timestamps arrive as ISO 8601 strings without a timezone suffix and
/// represent UTC+7 wall-clock time. Internally every instant is stored in UTC
/// so comparisons and formatting never depend on the device's local timezone.
abstract final class WibTime {
  static const Duration wibOffset = Duration(hours: 7);

  static const List<String> _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static final RegExp _isoPattern = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.(\d+))?)?)?(Z|[+-]\d{2}:?\d{2})?$',
  );

  /// Parses an ISO 8601 server timestamp (WIB, UTC+7 when no zone is given)
  /// or date (`YYYY-MM-DD`) into a UTC [DateTime] instant.
  static DateTime parse(String raw) {
    final trimmed = raw.trim();
    final match = _isoPattern.firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid WIB timestamp', raw);
    }

    final zone = match.group(8);
    if (zone != null) {
      return DateTime.parse(trimmed).toUtc();
    }

    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = match.group(4) != null ? int.parse(match.group(4)!) : 0;
    final minute = match.group(5) != null ? int.parse(match.group(5)!) : 0;
    final second = match.group(6) != null ? int.parse(match.group(6)!) : 0;
    final frac = match.group(7);
    var millisecond = 0;
    if (frac != null && frac.isNotEmpty) {
      final padded = frac.padRight(3, '0').substring(0, 3);
      millisecond = int.parse(padded);
    }

    final wallAsUtc = DateTime.utc(
      year,
      month,
      day,
      hour,
      minute,
      second,
      millisecond,
    );
    if (wallAsUtc.year != year ||
        wallAsUtc.month != month ||
        wallAsUtc.day != day ||
        wallAsUtc.hour != hour ||
        wallAsUtc.minute != minute ||
        wallAsUtc.second != second) {
      throw FormatException('Out-of-range WIB timestamp', raw);
    }
    return wallAsUtc.subtract(wibOffset);
  }

  /// Converts an instant into a UTC [DateTime] whose fields hold WIB wall time.
  static DateTime toWibWall(DateTime instant) {
    return instant.toUtc().add(wibOffset);
  }

  /// Formats [instant] as `YYYY-MM-DD` in WIB.
  static String formatIsoDate(DateTime instant) {
    final wib = toWibWall(instant);
    return '${wib.year.toString().padLeft(4, '0')}-'
        '${wib.month.toString().padLeft(2, '0')}-'
        '${wib.day.toString().padLeft(2, '0')}';
  }

  /// Formats [instant] as Indonesian date: `Senin, 14 Desember 2026`.
  static String formatDate(DateTime instant) {
    final wib = toWibWall(instant);
    final dayName = _dayNames[wib.weekday - 1];
    final monthName = _monthNames[wib.month - 1];
    return '$dayName, ${wib.day} $monthName ${wib.year}';
  }

  /// Formats [instant] as `HH:mm` in WIB.
  static String formatTime(DateTime instant) {
    final wib = toWibWall(instant);
    return '${wib.hour.toString().padLeft(2, '0')}:${wib.minute.toString().padLeft(2, '0')}';
  }

  /// Formats [instant] as `HH.mm.ss` in WIB (matching the header clock pill).
  static String formatClockSeconds(DateTime instant) {
    final wib = toWibWall(instant);
    return '${wib.hour.toString().padLeft(2, '0')}.'
        '${wib.minute.toString().padLeft(2, '0')}.'
        '${wib.second.toString().padLeft(2, '0')}';
  }

  /// Formats [instant] as `Senin, 14 Desember 2026 | 08.12.00` in WIB.
  static String formatHeaderDateTime(DateTime instant) {
    return '${formatDate(instant)} | ${formatClockSeconds(instant)}';
  }

  /// Formats a duration in Indonesian hours and minutes (e.g. `2 jam 15 menit`).
  static String formatRemainingHoursMinutes(int seconds) {
    final clamped = seconds < 0 ? 0 : seconds;
    final totalMinutes = (clamped / 60).ceil();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours > 0 && minutes > 0) {
      return '$hours jam $minutes menit';
    }
    if (hours > 0) {
      return '$hours jam';
    }
    return '$minutes menit';
  }
}

/// Monotonic server-synced clock fed by HTTP `Date` response headers.
class ServerClock extends ChangeNotifier {
  ServerClock({
    Duration Function()? monotonicClock,
    DateTime Function()? fallbackWallClock,
  }) : _monotonicClock = monotonicClock ?? defaultMonotonicClock,
       _fallbackWallClock = fallbackWallClock ?? (() => DateTime.now().toUtc());

  final Duration Function() _monotonicClock;
  final DateTime Function() _fallbackWallClock;

  DateTime? _syncedServerUtc;
  Duration? _syncedAtMonotonic;

  bool get isSynced => _syncedServerUtc != null && _syncedAtMonotonic != null;

  /// Current instant in UTC, advanced monotonically since the last HTTP sync.
  DateTime now() {
    final baseUtc = _syncedServerUtc;
    final baseMonotonic = _syncedAtMonotonic;
    if (baseUtc != null && baseMonotonic != null) {
      return baseUtc.add(_monotonicClock() - baseMonotonic);
    }
    return _fallbackWallClock().toUtc();
  }

  /// Updates the clock from an HTTP `Date` header (RFC 7231 / IMF-fixdate).
  void syncFromHttpDateHeader(String? dateHeader) {
    if (dateHeader == null || dateHeader.trim().isEmpty) return;
    try {
      final parsed = HttpDate.parse(dateHeader.trim()).toUtc();
      _syncedServerUtc = parsed;
      _syncedAtMonotonic = _monotonicClock();
      notifyListeners();
    } on Exception {
      // Ignore malformed server Date header.
    }
  }
}
