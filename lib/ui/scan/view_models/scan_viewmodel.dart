import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/location/location_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../data/services/qr_capture/qr_capture_service.dart';
import '../../../domain/models/attendance.dart';
import '../../../domain/models/location_verdict.dart';
import '../../../domain/use_cases/check_location_use_case.dart';
import '../../../domain/use_cases/submit_attendance_use_case.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/wib_time.dart';

/// Camera initialization error mapped for the UI layer.
enum QrCameraError { permissionDenied, unavailable }

/// Lifecycle stages of the QR scan and location-checked submit flow.
enum ScanPhase {
  initializingCamera,
  scanning,
  recognized,
  submittingLocation,
  success,
  autoReopening,
  canRescan,
  stoppedError,
  locationIssue,
  cameraDenied,
  cameraUnavailable,
  cancelled,
}

/// Summary returned to [HomeScreen] when [ScanScreen] finishes or is closed.
enum ScanReturnKind {
  success,
  autoClosed,
  cooldown,
  stopped,
  failed,
  uncertain,
}

final class ScanScreenOutcome {
  const ScanScreenOutcome({
    required this.kind,
    this.message,
    this.cooldownSeconds,
    this.isLocationError = false,
    this.isDeviceError = false,
  });

  final ScanReturnKind kind;
  final String? message;
  final int? cooldownSeconds;
  final bool isLocationError;
  final bool isDeviceError;
}

/// ViewModel driving [ScanScreen].
class ScanViewModel extends ChangeNotifier {
  ScanViewModel({
    required QrCaptureService qrCaptureService,
    required SubmitAttendanceUseCase submitAttendanceUseCase,
    required LocationRepository locationRepository,
    Duration Function()? monotonicClock,
    this.successCloseDelay = const Duration(milliseconds: 1150),
    this.errorCloseDelay = const Duration(milliseconds: 1700),
  }) : _qrCaptureService = qrCaptureService,
       _submitAttendanceUseCase = submitAttendanceUseCase,
       _locationRepository = locationRepository,
       _monotonicClock = monotonicClock ?? defaultMonotonicClock {
    openAppSettings = Command0(_openAppSettings);
    openLocationSettings = Command0(_openLocationSettings);
  }

  final QrCaptureService _qrCaptureService;
  final SubmitAttendanceUseCase _submitAttendanceUseCase;
  final LocationRepository _locationRepository;
  final Duration Function() _monotonicClock;

  final Duration successCloseDelay;
  final Duration errorCloseDelay;

  late final Command0<bool> openAppSettings;
  late final Command0<bool> openLocationSettings;

  ScanPhase _phase = ScanPhase.initializingCamera;
  ScanPhase get phase => _phase;

  String? _feedbackTitle;
  String? get feedbackTitle => _feedbackTitle;

  String? _feedbackMessage;
  String? get feedbackMessage => _feedbackMessage;

  LocationVerdictRejected? _rejection;
  LocationVerdictRejected? get rejection => _rejection;

  ScanScreenOutcome? _pendingReturnOutcome;
  ScanScreenOutcome? get pendingReturnOutcome => _pendingReturnOutcome;

  int _previewGeneration = 0;
  int get previewGeneration => _previewGeneration;

  bool _disposed = false;
  bool _previewStarted = false;
  bool _submittedForCurrentScan = false;
  bool _isSubmitting = false;
  bool _cancelledByFocusOrBack = false;
  bool _warmUpStarted = false;

  String? _capturedToken;
  Duration? _qrReadAtMonotonic;
  LocationVerdictOk? _warmUpVerdict;
  Completer<void>? _cancelCompleter;
  Timer? _autoActionTimer;

  /// Starts acquiring a fresh location sample immediately when the scanner opens.
  void startWarmUp() {
    if (_disposed || _warmUpStarted) return;
    _warmUpStarted = true;
    unawaited(_runWarmUp());
  }

  Future<void> _runWarmUp() async {
    final verdict = await _submitAttendanceUseCase.warmUpLocation();
    if (!_disposed && verdict != null) {
      _warmUpVerdict = verdict;
    }
  }

  /// Forwards real barcode detections from `MobileScannerPreview` into [QrCaptureService].
  void onQrDetected(String rawValue) {
    _qrCaptureService.onBarcodeDetected(rawValue);
  }

  /// Called once the injected camera preview reports it is actively running.
  Future<void> onPreviewRunning() async {
    if (_disposed ||
        _previewStarted ||
        _phase != ScanPhase.initializingCamera) {
      return;
    }

    _previewStarted = true;
    _cancelledByFocusOrBack = false;
    _phase = ScanPhase.scanning;
    startWarmUp();

    final cancelCompleter = Completer<void>();
    _cancelCompleter = cancelCompleter;
    notifyListeners();

    final token = await _qrCaptureService.captureAfterPreviewStarted(
      cancelSignal: cancelCompleter.future,
    );

    if (_disposed ||
        _cancelledByFocusOrBack ||
        cancelCompleter.isCompleted ||
        token == null) {
      return;
    }

    _capturedToken = token;
    _qrReadAtMonotonic = _monotonicClock();
    _phase = ScanPhase.recognized;
    notifyListeners();

    await _submitCurrentToken();
  }

  /// Called when the camera preview reports permission denial or unavailability.
  void onCameraError(QrCameraError error) {
    if (_disposed) return;
    _cancelPendingCapture();
    _phase = error == QrCameraError.permissionDenied
        ? ScanPhase.cameraDenied
        : ScanPhase.cameraUnavailable;
    notifyListeners();
  }

  /// Cancels an active scan or pending submit when leaving the screen or losing focus.
  void cancelOnFocusLost() {
    if (_disposed) return;
    _cancelledByFocusOrBack = true;
    _autoActionTimer?.cancel();
    if (_phase == ScanPhase.initializingCamera ||
        _phase == ScanPhase.scanning ||
        _phase == ScanPhase.recognized) {
      _cancelPendingCapture();
      _phase = ScanPhase.cancelled;
      notifyListeners();
    }
  }

  /// Retries location verification and submit for the already-captured token.
  Future<void> retrySubmit() async {
    if (_disposed || _capturedToken == null || _isSubmitting) return;
    if (_phase != ScanPhase.locationIssue) return;
    _submittedForCurrentScan = false;
    _cancelledByFocusOrBack = false;
    _qrReadAtMonotonic = _monotonicClock();
    await _submitCurrentToken();
  }

  /// Restarts the camera preview & scan flow after cancellation, expired QR, or error.
  void restartScan() {
    if (_disposed) return;
    _autoActionTimer?.cancel();
    _cancelPendingCapture();
    _previewStarted = false;
    _submittedForCurrentScan = false;
    _isSubmitting = false;
    _cancelledByFocusOrBack = false;
    _capturedToken = null;
    _qrReadAtMonotonic = null;
    _feedbackTitle = null;
    _feedbackMessage = null;
    _rejection = null;
    _pendingReturnOutcome = null;
    _previewGeneration++;
    _phase = ScanPhase.initializingCamera;
    notifyListeners();
  }

  Future<void> _submitCurrentToken() async {
    final token = _capturedToken;
    if (_disposed ||
        token == null ||
        _submittedForCurrentScan ||
        _isSubmitting ||
        _cancelledByFocusOrBack) {
      return;
    }

    _submittedForCurrentScan = true;
    _isSubmitting = true;
    _rejection = null;
    _feedbackTitle = 'Mengirim presensi...';
    _feedbackMessage = 'Mohon tunggu, data sedang diproses';
    _phase = ScanPhase.submittingLocation;
    notifyListeners();

    try {
      final result = await _submitAttendanceUseCase.submit(
        qrToken: token,
        warmUpVerdict: _warmUpVerdict,
        qrReadAtMonotonic: _qrReadAtMonotonic,
        isCancelled: () => _disposed || _cancelledByFocusOrBack,
      );
      if (_disposed) return;

      switch (result) {
        case Ok<AttendanceSubmitOutcome>(:final value):
          _handleOutcome(value);
        case Error<AttendanceSubmitOutcome>():
          _feedbackTitle = 'Lokasi tidak ditemukan';
          _feedbackMessage =
              'Gagal memeriksa lokasi perangkat. Silakan coba lagi.';
          _phase = ScanPhase.locationIssue;
      }
      notifyListeners();
    } finally {
      _isSubmitting = false;
    }
  }

  void _handleOutcome(AttendanceSubmitOutcome outcome) {
    switch (outcome) {
      case AttendanceSubmitSuccess(:final result):
        _handleScanSuccess(result);
      case AttendanceSubmitRejected(:final verdict):
        _rejection = verdict;
        _feedbackTitle = 'Lokasi tidak ditemukan';
        _feedbackMessage = '${verdict.message} ${verdict.guidance}';
        _phase = ScanPhase.locationIssue;
      case AttendanceSubmitApiError(:final error):
        _handleApiError(error);
      case AttendanceSubmitUncertain():
        _feedbackTitle = 'Status presensi belum pasti';
        _feedbackMessage =
            'Koneksi terputus saat mengirim. Silakan cek riwayat pada beranda.';
        _phase = ScanPhase.stoppedError;
        _scheduleReturn(
          ScanScreenOutcome(
            kind: ScanReturnKind.uncertain,
            message: 'Status presensi belum pasti',
          ),
          errorCloseDelay,
        );
      case AttendanceSubmitCancelled():
        _phase = ScanPhase.cancelled;
    }
  }

  void _handleScanSuccess(ScanResult result) {
    if (result.autoClosed) {
      _feedbackTitle = 'Shift Lama Ditutup';
      _feedbackMessage =
          'Shift sebelumnya telah ditutup otomatis. Silakan scan lagi untuk mencatat masuk shift baru.';
      _phase = ScanPhase.success;
      _scheduleReturn(
        ScanScreenOutcome(
          kind: ScanReturnKind.autoClosed,
          message: _feedbackMessage,
          cooldownSeconds: result.retryAfterSeconds ?? 30,
        ),
        successCloseDelay,
      );
      return;
    }

    _feedbackTitle = 'Presensi berhasil';
    _feedbackMessage = result.message;
    _phase = ScanPhase.success;
    _scheduleReturn(
      ScanScreenOutcome(
        kind: ScanReturnKind.success,
        message: result.message,
        cooldownSeconds: result.retryAfterSeconds ?? 30,
      ),
      successCloseDelay,
    );
  }

  void _handleApiError(ApiException error) {
    switch (error.code) {
      case ApiErrorCode.qrUsed:
      case ApiErrorCode.qrInactive:
        _feedbackTitle = 'QR Tidak Aktif';
        _feedbackMessage = error.message;
        _phase = ScanPhase.autoReopening;
        _autoActionTimer?.cancel();
        _autoActionTimer = Timer(errorCloseDelay, () {
          if (!_disposed && _phase == ScanPhase.autoReopening) {
            restartScan();
          }
        });
      case ApiErrorCode.invalidQr:
        _feedbackTitle = 'QR Tidak Sah';
        _feedbackMessage = error.message;
        _phase = ScanPhase.canRescan;
      case ApiErrorCode.scanCooldown:
        final seconds = error.retryAfterSeconds ?? 30;
        _feedbackTitle = 'Scan terlalu cepat';
        _feedbackMessage = error.message;
        _phase = ScanPhase.stoppedError;
        _scheduleReturn(
          ScanScreenOutcome(
            kind: ScanReturnKind.cooldown,
            message: error.message,
            cooldownSeconds: seconds,
          ),
          errorCloseDelay,
        );
      case ApiErrorCode.minWork:
        final remaining = error.retryAfterSeconds;
        final remainingText = remaining != null
            ? ' Sisa waktu kerja: ${WibTime.formatRemainingHoursMinutes(remaining)}.'
            : '';
        _feedbackTitle = 'Belum Waktu Pulang';
        _feedbackMessage = '${error.message}$remainingText';
        _phase = ScanPhase.stoppedError;
        _scheduleReturn(
          ScanScreenOutcome(
            kind: ScanReturnKind.failed,
            message: _feedbackMessage,
          ),
          errorCloseDelay,
        );
      case ApiErrorCode.outsideRadius:
      case ApiErrorCode.locationInactive:
      case ApiErrorCode.gpsBlocked:
        _feedbackTitle = 'Lokasi Ditolak';
        _feedbackMessage = error.message;
        _phase = ScanPhase.stoppedError;
        _scheduleReturn(
          ScanScreenOutcome(
            kind: ScanReturnKind.failed,
            message: error.message,
            isLocationError: true,
          ),
          errorCloseDelay,
        );
      default:
        _feedbackTitle = 'Presensi gagal';
        _feedbackMessage = error.message;
        _phase = ScanPhase.stoppedError;
        _scheduleReturn(
          ScanScreenOutcome(
            kind: ScanReturnKind.failed,
            message: error.message,
            isDeviceError: error.isSessionLost,
          ),
          errorCloseDelay,
        );
    }
  }

  void _scheduleReturn(ScanScreenOutcome outcome, Duration delay) {
    _autoActionTimer?.cancel();
    _autoActionTimer = Timer(delay, () {
      if (!_disposed) {
        _pendingReturnOutcome = outcome;
        notifyListeners();
      }
    });
  }

  void _cancelPendingCapture() {
    final completer = _cancelCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  Future<Result<bool>> _openAppSettings() async {
    return Result.ok(await _locationRepository.openAppSettings());
  }

  Future<Result<bool>> _openLocationSettings() async {
    return Result.ok(await _locationRepository.openLocationSettings());
  }

  @override
  void dispose() {
    _disposed = true;
    _autoActionTimer?.cancel();
    _cancelPendingCapture();
    super.dispose();
  }
}
