import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/location/location_repository.dart';
import '../../../data/services/qr_capture/qr_capture_service.dart';
import '../../../domain/models/location_verdict.dart';
import '../../../domain/use_cases/submit_attendance_use_case.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Camera initialization error mapped for the UI layer.
enum QrCameraError { permissionDenied, unavailable }

/// Lifecycle stages of the simulated QR scan and location-checked submit flow.
enum ScanPhase {
  initializingCamera,
  scanning,
  recognized,
  submittingLocation,
  success,
  locationIssue,
  cameraDenied,
  cameraUnavailable,
  cancelled,
}

/// ViewModel driving [ScanScreen].
class ScanViewModel extends ChangeNotifier {
  ScanViewModel({
    required QrCaptureService qrCaptureService,
    required SubmitAttendanceUseCase submitAttendanceUseCase,
    required LocationRepository locationRepository,
  }) : _qrCaptureService = qrCaptureService,
       _submitAttendanceUseCase = submitAttendanceUseCase,
       _locationRepository = locationRepository {
    openAppSettings = Command0(_openAppSettings);
    openLocationSettings = Command0(_openLocationSettings);
  }

  final QrCaptureService _qrCaptureService;
  final SubmitAttendanceUseCase _submitAttendanceUseCase;
  final LocationRepository _locationRepository;

  late final Command0<bool> openAppSettings;
  late final Command0<bool> openLocationSettings;

  ScanPhase _phase = ScanPhase.initializingCamera;
  ScanPhase get phase => _phase;

  String? _successMessage;
  String? get successMessage => _successMessage;

  LocationVerdictRejected? _rejection;
  LocationVerdictRejected? get rejection => _rejection;

  String? _submitErrorMessage;
  String? get submitErrorMessage => _submitErrorMessage;

  int _previewGeneration = 0;
  int get previewGeneration => _previewGeneration;

  bool _disposed = false;
  bool _previewStarted = false;
  bool _submittedForCurrentScan = false;
  bool _isSubmitting = false;
  String? _capturedToken;
  Completer<void>? _cancelCompleter;

  /// Called once the injected camera preview reports it is actively running.
  Future<void> onPreviewRunning() async {
    if (_disposed ||
        _previewStarted ||
        _phase != ScanPhase.initializingCamera) {
      return;
    }

    _previewStarted = true;
    _phase = ScanPhase.scanning;
    final cancelCompleter = Completer<void>();
    _cancelCompleter = cancelCompleter;
    notifyListeners();

    final token = await _qrCaptureService.captureAfterPreviewStarted(
      cancelSignal: cancelCompleter.future,
    );

    if (_disposed || cancelCompleter.isCompleted || token == null) {
      return;
    }

    _capturedToken = token;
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

  /// Cancels an active scan delay when leaving the screen or losing focus.
  void cancelOnFocusLost() {
    if (_disposed) return;
    if (_phase == ScanPhase.initializingCamera ||
        _phase == ScanPhase.scanning) {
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
    await _submitCurrentToken();
  }

  /// Restarts the camera preview & scan flow after cancellation or camera error.
  void restartScan() {
    if (_disposed) return;
    _cancelPendingCapture();
    _previewStarted = false;
    _submittedForCurrentScan = false;
    _isSubmitting = false;
    _capturedToken = null;
    _successMessage = null;
    _rejection = null;
    _submitErrorMessage = null;
    _previewGeneration++;
    _phase = ScanPhase.initializingCamera;
    notifyListeners();
  }

  Future<void> _submitCurrentToken() async {
    final token = _capturedToken;
    if (_disposed ||
        token == null ||
        _submittedForCurrentScan ||
        _isSubmitting) {
      return;
    }

    _submittedForCurrentScan = true;
    _isSubmitting = true;
    _rejection = null;
    _submitErrorMessage = null;
    _phase = ScanPhase.submittingLocation;
    notifyListeners();

    try {
      final result = await _submitAttendanceUseCase.submit(qrToken: token);
      if (_disposed) return;

      switch (result) {
        case Ok<AttendanceSubmitOutcome>(:final value):
          switch (value) {
            case AttendanceSubmitSuccess(:final message):
              _successMessage = message;
              _phase = ScanPhase.success;
            case AttendanceSubmitRejected(:final verdict):
              _rejection = verdict;
              _phase = ScanPhase.locationIssue;
          }
        case Error<AttendanceSubmitOutcome>():
          _submitErrorMessage =
              'Gagal memeriksa lokasi perangkat. Silakan coba lagi.';
          _phase = ScanPhase.locationIssue;
      }
      notifyListeners();
    } finally {
      _isSubmitting = false;
    }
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
    _cancelPendingCapture();
    super.dispose();
  }
}
