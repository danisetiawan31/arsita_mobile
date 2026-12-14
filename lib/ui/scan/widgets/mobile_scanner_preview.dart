import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../view_models/scan_viewmodel.dart';

typedef QrScannerPreviewBuilder =
    Widget Function(
      BuildContext context, {
      required VoidCallback onPreviewRunning,
      required void Function(QrCameraError error) onCameraError,
    });

/// Default camera preview backed by `mobile_scanner`.
///
/// Ignores real barcodes in Phase 1c and reports only preview running/error states.
Widget buildMobileScannerPreview(
  BuildContext context, {
  required VoidCallback onPreviewRunning,
  required void Function(QrCameraError error) onCameraError,
}) {
  return _MobileScannerPreview(
    onPreviewRunning: onPreviewRunning,
    onCameraError: onCameraError,
  );
}

class _MobileScannerPreview extends StatefulWidget {
  const _MobileScannerPreview({
    required this.onPreviewRunning,
    required this.onCameraError,
  });

  final VoidCallback onPreviewRunning;
  final void Function(QrCameraError error) onCameraError;

  @override
  State<_MobileScannerPreview> createState() => _MobileScannerPreviewState();
}

class _MobileScannerPreviewState extends State<_MobileScannerPreview> {
  late final MobileScannerController _controller;
  bool _reportedRunning = false;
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
      // Real barcodes are ignored in Phase 1c (simulator only).
      onDetect: (_) {},
      errorBuilder: (context, error) => const SizedBox.shrink(),
      placeholderBuilder: (context) =>
          const Center(child: CircularProgressIndicator()),
    );
  }
}
