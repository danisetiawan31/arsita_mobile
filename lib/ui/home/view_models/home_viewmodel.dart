import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/attendance/attendance_repository.dart';
import '../../../data/repositories/profile/profile_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/attendance.dart';
import '../../../utils/result.dart';
import '../../../utils/wib_time.dart';
import '../../scan/view_models/scan_viewmodel.dart';
import '../daily_quotes.dart';

enum HomeScanButtonMode { ready, retry, cooldown, complete }

enum HomeStatusKind {
  idle,
  success,
  locationError,
  deviceError,
  otherError,
  stopped,
  cooldown,
}

/// ViewModel driving the attendance home screen (`Beranda`).
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required AttendanceRepository attendanceRepository,
    required ProfileRepository profileRepository,
    required SessionRepository sessionRepository,
    required ServerClock serverClock,
  }) : _attendanceRepository = attendanceRepository,
       _profileRepository = profileRepository,
       _sessionRepository = sessionRepository,
       _serverClock = serverClock;

  final AttendanceRepository _attendanceRepository;
  final ProfileRepository _profileRepository;
  final SessionRepository _sessionRepository;
  final ServerClock _serverClock;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isOffline = false;
  bool get isOffline => _isOffline || _sessionRepository.isOfflineNotice;

  TodayScheduleStatus? _todayStatus;
  TodayScheduleStatus? get todayStatus => _todayStatus;

  String? _jamMasuk;
  String? get jamMasuk => _jamMasuk;

  String? _jamPulang;
  String? get jamPulang => _jamPulang;

  String? _nightShiftStartDate;
  String? get nightShiftStartDate => _nightShiftStartDate;

  int _cooldownSeconds = 0;
  int get cooldownSeconds => _cooldownSeconds;

  HomeStatusKind _statusKind = HomeStatusKind.idle;
  HomeStatusKind get statusKind => _statusKind;

  String _statusMessage = 'Silakan klik Mulai Scan untuk absen';
  String get statusMessage => _statusMessage;

  String _statusHint =
      'Setelah kamera terbuka, arahkan ke barcode presensi di dalam bingkai';
  String get statusHint => _statusHint;

  bool _showStatusCard = true;
  bool get showStatusCard => _showStatusCard;

  bool _hadFailedOrStoppedAttempt = false;
  Timer? _cooldownTimer;
  Timer? _hideCardTimer;
  bool _disposed = false;

  bool get isCompleteOneShift {
    final today = _todayStatus;
    if (today == null) return false;
    return today.status == TodayAttendanceStatus.sudahPulang &&
        today.shifts.length <= 1;
  }

  HomeScanButtonMode get scanButtonMode {
    if (_cooldownSeconds > 0) return HomeScanButtonMode.cooldown;
    if (isCompleteOneShift) return HomeScanButtonMode.complete;
    if (_hadFailedOrStoppedAttempt) return HomeScanButtonMode.retry;
    return HomeScanButtonMode.ready;
  }

  bool get showDailyQuote {
    final today = _todayStatus;
    if (today == null) return false;
    return today.status != TodayAttendanceStatus.belum || _jamMasuk != null;
  }

  ({String greeting, String quote})? get dailyQuote {
    if (!showDailyQuote) return null;
    final today = _todayStatus;
    final shiftNumber = (today != null && today.shifts.isNotEmpty)
        ? today.shifts.first.shift
        : null;
    return DailyQuotes.forContext(
      nowInstant: _serverClock.now(),
      userName: _profileRepository.profile?.name ?? 'Pegawai',
      shiftNumber: shiftNumber,
      checkedOut: today?.status == TodayAttendanceStatus.sudahPulang,
    );
  }

  /// Loads today's schedule status, recent history (including yesterday for night shifts), and profile.
  Future<void> load({bool preserveStatusBanner = false}) async {
    if (_disposed) return;
    _isLoading = _todayStatus == null;
    _errorMessage = null;
    notifyListeners();

    await _profileRepository.loadProfile();
    if (_disposed) return;

    final now = _serverClock.now();
    final todayIso = WibTime.formatIsoDate(now);
    final yesterdayIso = WibTime.formatIsoDate(
      now.subtract(const Duration(days: 1)),
    );

    final results = await Future.wait([
      _attendanceRepository.today(),
      _attendanceRepository.history(
        from: yesterdayIso,
        to: todayIso,
        perPage: 50,
      ),
    ]);
    if (_disposed) return;

    final todayResult = results[0] as Result<TodayScheduleStatus>;
    final historyResult = results[1] as Result<List<AttendanceHistoryRecord>>;

    _isLoading = false;

    switch (todayResult) {
      case Error<TodayScheduleStatus>(:final error):
        if (error is ApiException && error.isNetworkFailure) {
          _isOffline = true;
          _errorMessage = error.message;
        } else if (error is ApiException) {
          _isOffline = false;
          _errorMessage = error.message;
        } else {
          _errorMessage = 'Gagal memuat data kehadiran.';
        }
        notifyListeners();
        return;
      case Ok<TodayScheduleStatus>(:final value):
        _isOffline = false;
        _todayStatus = value;
        _computeTiles(
          today: value,
          records: historyResult is Ok<List<AttendanceHistoryRecord>>
              ? historyResult.value
              : const [],
        );
        if (!preserveStatusBanner) {
          if (isCompleteOneShift) {
            _showStatusCard = false;
          } else {
            _resetStatusCardToIdle();
          }
        }
    }

    notifyListeners();
  }

  void _computeTiles({
    required TodayScheduleStatus today,
    required List<AttendanceHistoryRecord> records,
  }) {
    final openSince = today.openSince;
    String? nightStart;
    if (openSince != null) {
      final openDate = WibTime.formatIsoDate(openSince);
      if (openDate != today.scheduleDate) {
        nightStart = openDate;
      }
    }
    _nightShiftStartDate = nightStart;

    // Sort chronologically (oldest first) for pairing.
    final sorted = List<AttendanceHistoryRecord>.from(records)
      ..sort((a, b) => a.scannedAt.compareTo(b.scannedAt));

    final todayRecords = sorted
        .where((r) => WibTime.formatIsoDate(r.scannedAt) == today.scheduleDate)
        .toList();

    String? masuk;
    String? pulang;

    if (nightStart != null && openSince != null) {
      masuk = WibTime.formatTime(openSince);
      final afterOpen = sorted.where(
        (r) => r.isCheckOut && r.scannedAt.isAfter(openSince),
      );
      if (afterOpen.isNotEmpty) {
        pulang = WibTime.formatTime(afterOpen.last.scannedAt);
      }
    } else {
      final checkIns = todayRecords.where((r) => r.isCheckIn).toList();
      final checkOuts = todayRecords.where((r) => r.isCheckOut).toList();

      if (today.status == TodayAttendanceStatus.sudahMasuk &&
          openSince != null) {
        masuk = WibTime.formatTime(openSince);
        pulang = null;
      } else if (checkIns.isNotEmpty) {
        masuk = WibTime.formatTime(
          today.shifts.length > 1
              ? checkIns.last.scannedAt
              : checkIns.first.scannedAt,
        );
        if (checkOuts.isNotEmpty) {
          pulang = WibTime.formatTime(checkOuts.last.scannedAt);
        }
      } else if (checkOuts.isNotEmpty) {
        // Cross-midnight checkout on a shift closed today where yesterday's entry is in sorted.
        final yesterdayCheckIns = sorted.where((r) => r.isCheckIn).toList();
        if (yesterdayCheckIns.isNotEmpty &&
            yesterdayCheckIns.last.scannedAt.isBefore(
              checkOuts.last.scannedAt,
            )) {
          masuk = WibTime.formatTime(yesterdayCheckIns.last.scannedAt);
        }
        pulang = WibTime.formatTime(checkOuts.last.scannedAt);
      }
    }

    _jamMasuk = masuk;
    _jamPulang = pulang;
  }

  /// Processes the outcome returned from [ScanScreen], refreshes home, and updates button/card states.
  Future<void> handleScanOutcome(ScanScreenOutcome? outcome) async {
    if (_disposed || outcome == null) return;

    switch (outcome.kind) {
      case ScanReturnKind.success:
        _hadFailedOrStoppedAttempt = false;
        _statusKind = HomeStatusKind.success;
        _statusMessage = outcome.message ?? 'Presensi berhasil';
        _statusHint = 'Data presensi berhasil diproses';
        _showStatusCard = true;
        if ((outcome.cooldownSeconds ?? 0) > 0) {
          _startCooldown(outcome.cooldownSeconds!);
        }
        await load(preserveStatusBanner: true);
        if (isCompleteOneShift) {
          _hideCardTimer?.cancel();
          _hideCardTimer = Timer(const Duration(milliseconds: 1800), () {
            if (!_disposed) {
              _showStatusCard = false;
              notifyListeners();
            }
          });
        }
      case ScanReturnKind.autoClosed:
        _hadFailedOrStoppedAttempt = false;
        _statusKind = HomeStatusKind.success;
        _statusMessage =
            outcome.message ??
            'Shift lama telah ditutup. Silakan scan ulang untuk masuk.';
        _statusHint = 'Silakan scan lagi untuk mencatat masuk shift baru.';
        _showStatusCard = true;
        if ((outcome.cooldownSeconds ?? 0) > 0) {
          _startCooldown(outcome.cooldownSeconds!);
        }
        await load(preserveStatusBanner: true);
      case ScanReturnKind.cooldown:
        _hadFailedOrStoppedAttempt = true;
        _statusKind = HomeStatusKind.cooldown;
        _statusMessage = outcome.message ?? 'Scan terlalu cepat.';
        _statusHint = 'Scan kembali setelah hitung mundur selesai.';
        _showStatusCard = true;
        _startCooldown(outcome.cooldownSeconds ?? 30);
        notifyListeners();
      case ScanReturnKind.stopped:
        _hadFailedOrStoppedAttempt = true;
        _statusKind = HomeStatusKind.stopped;
        _statusMessage = 'Pemindaian dihentikan';
        _statusHint = 'Tekan Scan Lagi untuk mencoba presensi kembali.';
        _showStatusCard = true;
        notifyListeners();
      case ScanReturnKind.failed:
        _hadFailedOrStoppedAttempt = true;
        _statusKind = outcome.isLocationError
            ? HomeStatusKind.locationError
            : (outcome.isDeviceError
                  ? HomeStatusKind.deviceError
                  : HomeStatusKind.otherError);
        _statusMessage = outcome.message ?? 'Presensi gagal';
        _statusHint = outcome.isLocationError
            ? 'Mohon aktifkan lokasi/GPS Anda terlebih dahulu, lalu coba presensi kembali.'
            : (outcome.isDeviceError
                  ? 'Silakan logout kemudian login kembali, lalu coba presensi kembali.'
                  : 'Silakan periksa pesan di atas lalu coba kembali.');
        _showStatusCard = true;
        notifyListeners();
      case ScanReturnKind.uncertain:
        _hadFailedOrStoppedAttempt = true;
        _statusKind = HomeStatusKind.otherError;
        _statusMessage = 'Status presensi belum pasti';
        _statusHint = 'Memeriksa data terbaru dari server...';
        _showStatusCard = true;
        await load(preserveStatusBanner: true);
    }
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    _cooldownSeconds = seconds > 0 ? seconds : 0;
    if (_cooldownSeconds == 0) return;

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        _cooldownSeconds = 0;
        timer.cancel();
        if (_statusKind == HomeStatusKind.cooldown) {
          _resetStatusCardToIdle();
        }
      } else {
        _cooldownSeconds--;
      }
      notifyListeners();
    });
  }

  void _resetStatusCardToIdle() {
    _statusKind = HomeStatusKind.idle;
    _statusMessage = 'Silakan klik Mulai Scan untuk absen';
    _statusHint =
        'Setelah kamera terbuka, arahkan ke barcode presensi di dalam bingkai';
    _showStatusCard = true;
  }

  @override
  void dispose() {
    _disposed = true;
    _cooldownTimer?.cancel();
    _hideCardTimer?.cancel();
    super.dispose();
  }
}
