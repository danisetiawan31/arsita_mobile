import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../view_models/scan_viewmodel.dart';

typedef QrScannerPreviewBuilder =
    Widget Function(
      BuildContext context, {
      required VoidCallback onPreviewRunning,
      required void Function(QrCameraError error) onCameraError,
      void Function(String rawValue)? onQrDetected,
    });

/// Default camera preview backed by `mobile_scanner`.
///
/// Stops scanning immediately on the first non-empty barcode and forwards the
/// raw value unchanged.
Widget buildMobileScannerPreview(
  BuildContext context, {
  required VoidCallback onPreviewRunning,
  required void Function(QrCameraError error) onCameraError,
  void Function(String rawValue)? onQrDetected,
}) {
  return _MobileScannerPreview(
    onPreviewRunning: onPreviewRunning,
    onCameraError: onCameraError,
    onQrDetected: onQrDetected,
  );
}

class _MobileScannerPreview extends StatefulWidget {
  const _MobileScannerPreview({
    required this.onPreviewRunning,
    required this.onCameraError,
    this.onQrDetected,
  });

  final VoidCallback onPreviewRunning;
  final void Function(QrCameraError error) onCameraError;
  final void Function(String rawValue)? onQrDetected;

  @override
  State<_MobileScannerPreview> createState() => _MobileScannerPreviewState();
}

class _MobileScannerPreviewState extends State<_MobileScannerPreview> {
  late final MobileScannerController _controller;
  bool _reportedRunning = false;
  bool _captured = false;
  QrCameraError? _reportedError;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController();
    _controller.addListener(_onStateChanged);
  }

  void _onStateChanged() {
    final value = _controller.value;
    final error = value.error;
    if (error != null) {
      final mapped = error.errorCode == MobileScannerErrorCode.permissionDenied
          ? QrCameraError.permissionDenied
          : QrCameraError.unavailable;
      if (_reportedError != mapped) {
        _reportedError = mapped;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            widget.onCameraError(mapped);
          }
        });
      }
      return;
    }

    if (!_reportedRunning && value.isInitialized && value.isRunning) {
      _reportedRunning = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onPreviewRunning();
        }
      });
    }
  }

  void _handleDetect(BarcodeCapture capture) {
    if (_captured) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _captured = true;
        unawaited(_controller.stop());
        widget.onQrDetected?.call(raw);
        return;
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controller,
      onDetect: _handleDetect,
      errorBuilder: (context, error) => const SizedBox.shrink(),
      placeholderBuilder: (context) =>
          const Center(child: CircularProgressIndicator()),
    );
  }
}
