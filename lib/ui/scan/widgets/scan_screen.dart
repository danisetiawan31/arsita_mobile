import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../config/app_foreground_notifier.dart';
import '../../../config/dependencies.dart';
import '../../../domain/models/location_verdict.dart';
import '../../core/themes/app_colors.dart';
import '../../core/widgets/arsita_button.dart';
import '../view_models/scan_viewmodel.dart';
import 'mobile_scanner_preview.dart';

/// Full-screen QR attendance scanner matching `.agents/Design/02-beranda/camera-scanner.md`.
class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.viewModel,
    required this.previewBuilder,
    this.foregroundNotifier,
  });

  final ScanViewModel viewModel;
  final QrScannerPreviewBuilder previewBuilder;
  final AppForegroundNotifier? foregroundNotifier;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _popped = false;
  bool _playedFeedback = false;

  @override
  void initState() {
    super.initState();
    widget.foregroundNotifier?.addListener(_onForegroundChanged);
    widget.viewModel.addListener(_onVmChanged);
    widget.viewModel.startWarmUp();
  }

  void _onForegroundChanged() {
    if (widget.foregroundNotifier?.value == false) {
      widget.viewModel.cancelOnFocusLost();
    }
  }

  void _onVmChanged() {
    if (!mounted) return;
    final vm = widget.viewModel;

    if (vm.phase == ScanPhase.recognized && !_playedFeedback) {
      _playedFeedback = true;
      HapticFeedback.mediumImpact();
    } else if (vm.phase == ScanPhase.success) {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.mediumImpact();
    } else if (vm.phase == ScanPhase.initializingCamera) {
      _playedFeedback = false;
    }

    final pending = vm.pendingReturnOutcome;
    if (pending != null && !_popped) {
      _popped = true;
      if (context.canPop()) {
        context.pop(pending);
      }
    }
  }

  void _closeCancelled() {
    if (_popped) return;
    _popped = true;
    widget.viewModel.cancelOnFocusLost();
    if (context.canPop()) {
      context.pop(const ScanScreenOutcome(kind: ScanReturnKind.stopped));
    }
  }

  @override
  void dispose() {
    widget.foregroundNotifier?.removeListener(_onForegroundChanged);
    widget.viewModel.removeListener(_onVmChanged);
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = context.select<AppConfig, bool>(
      (config) => config.useFakeRepositories,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _closeCancelled();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.scannerSurface,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, _) {
              final vm = widget.viewModel;
              switch (vm.phase) {
                case ScanPhase.initializingCamera:
                case ScanPhase.scanning:
                  return _CameraScanView(
                    key: ValueKey('camera-${vm.previewGeneration}'),
                    isDemo: isDemo,
                    isScanning: vm.phase == ScanPhase.scanning,
                    previewBuilder: widget.previewBuilder,
                    onPreviewRunning: vm.onPreviewRunning,
                    onCameraError: vm.onCameraError,
                    onQrDetected: vm.onQrDetected,
                    onClose: _closeCancelled,
                  );
                case ScanPhase.recognized:
                case ScanPhase.submittingLocation:
                  return _ScannerFeedbackOverlay(
                    icon: const FaIcon(
                      FontAwesomeIcons.paperPlane,
                      color: Colors.white,
                      size: 22,
                    ),
                    title: vm.feedbackTitle ?? 'Mengirim presensi...',
                    message:
                        vm.feedbackMessage ??
                        'Mohon tunggu, data sedang diproses',
                    showProgress: true,
                    accentColor: AppColors.accentEnd,
                  );
                case ScanPhase.success:
                  return _ScannerFeedbackOverlay(
                    icon: const Icon(
                      Icons.check_circle_outline,
                      color: Colors.white,
                      size: 26,
                    ),
                    title: vm.feedbackTitle ?? 'Presensi berhasil',
                    message: vm.feedbackMessage ?? '',
                    accentColor: AppColors.successEnd,
                  );
                case ScanPhase.autoReopening:
                case ScanPhase.stoppedError:
                  return _ScannerFeedbackOverlay(
                    icon: const Icon(
                      Icons.error_outline,
                      color: Colors.white,
                      size: 26,
                    ),
                    title: vm.feedbackTitle ?? 'Presensi gagal',
                    message: vm.feedbackMessage ?? '',
                    accentColor: AppColors.destructiveEnd,
                    actionLabel: 'Kembali',
                    onAction: _closeCancelled,
                  );
                case ScanPhase.canRescan:
                  return _ScannerFeedbackOverlay(
                    icon: const Icon(
                      Icons.qr_code_2,
                      color: Colors.white,
                      size: 26,
                    ),
                    title: vm.feedbackTitle ?? 'QR Tidak Sah',
                    message: vm.feedbackMessage ?? 'QR bukan kode ARSITA.',
                    accentColor: AppColors.warningEnd,
                    actionLabel: 'Pindai Ulang',
                    onAction: vm.restartScan,
                    secondaryLabel: 'Kembali',
                    onSecondary: _closeCancelled,
                  );
                case ScanPhase.locationIssue:
                  return _LocationIssueView(
                    viewModel: vm,
                    onBack: _closeCancelled,
                  );
                case ScanPhase.cameraDenied:
                  return _ScannerFeedbackOverlay(
                    icon: const Icon(
                      Icons.no_photography_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                    title: 'Izin Kamera Ditolak',
                    message:
                        'Kamera ditolak atau tidak tersedia. Aktifkan izin kamera di Pengaturan.',
                    accentColor: AppColors.destructiveEnd,
                    actionLabel: 'Buka Pengaturan Aplikasi',
                    onAction: vm.openAppSettings.execute,
                    secondaryLabel: 'Coba Lagi',
                    onSecondary: vm.restartScan,
                  );
                case ScanPhase.cameraUnavailable:
                  return _ScannerFeedbackOverlay(
                    icon: const Icon(
                      Icons.videocam_off_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                    title: 'Kamera Tidak Tersedia',
                    message:
                        'Kamera ditolak atau tidak tersedia. Pastikan tidak dipakai aplikasi lain.',
                    accentColor: AppColors.destructiveEnd,
                    actionLabel: 'Coba Lagi',
                    onAction: vm.restartScan,
                    secondaryLabel: 'Kembali',
                    onSecondary: _closeCancelled,
                  );
                case ScanPhase.cancelled:
                  return _ScannerFeedbackOverlay(
                    icon: const Icon(
                      Icons.pause_circle_outline,
                      color: Colors.white,
                      size: 26,
                    ),
                    title: 'Pemindaian Dibatalkan',
                    message:
                        'Pemindaian dihentikan sebelum QR selesai diproses.',
                    accentColor: AppColors.mutedText,
                    actionLabel: 'Pindai Ulang',
                    onAction: vm.restartScan,
                    secondaryLabel: 'Kembali',
                    onSecondary: _closeCancelled,
                  );
              }
            },
          ),
        ),
      ),
    );
  }
}

class _CameraScanView extends StatefulWidget {
  const _CameraScanView({
    super.key,
    required this.isDemo,
    required this.isScanning,
    required this.previewBuilder,
    required this.onPreviewRunning,
    required this.onCameraError,
    required this.onQrDetected,
    required this.onClose,
  });

  final bool isDemo;
  final bool isScanning;
  final QrScannerPreviewBuilder previewBuilder;
  final VoidCallback onPreviewRunning;
  final void Function(QrCameraError error) onCameraError;
  final void Function(String rawValue) onQrDetected;
  final VoidCallback onClose;

  @override
  State<_CameraScanView> createState() => _CameraScanViewState();
}

class _CameraScanViewState extends State<_CameraScanView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _laserController;

  @override
  void initState() {
    super.initState();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      if (_laserController.isAnimating) {
        _laserController.stop();
      }
    } else if (!_laserController.isAnimating) {
      _laserController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _laserController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations && _laserController.isAnimating) {
      _laserController.stop();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.previewBuilder(
          context,
          onPreviewRunning: widget.onPreviewRunning,
          onCameraError: widget.onCameraError,
          onQrDetected: widget.onQrDetected,
        ),
        IgnorePointer(
          child: ColoredBox(color: Colors.black.withValues(alpha: 0.28)),
        ),
        LayoutBuilder(
          builder: (context, viewport) {
            final frameSize =
                ((viewport.maxWidth - 64) < (viewport.maxHeight * 0.34)
                        ? (viewport.maxWidth - 64)
                        : (viewport.maxHeight * 0.34))
                    .clamp(130.0, 283.0);
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (viewport.maxHeight - 32).clamp(0.0, 2000.0),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.scannerCard,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.qr_code_scanner,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.isScanning
                                      ? 'Arahkan ke barcode presensi'
                                      : 'Menyiapkan kamera...',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Posisikan barcode di dalam bingkai',
                                  style: TextStyle(
                                    color: AppColors.softFill,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.isDemo) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warningEnd,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'SIMULASI',
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: _ScanFrameBox(
                        size: frameSize,
                        laserAnimation: disableAnimations
                            ? null
                            : _laserController,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ArsitaButton(
                          label: 'Kembali',
                          icon: const Icon(Icons.arrow_back),
                          flatColor: AppColors.scannerCard,
                          borderRadius: 999,
                          onPressed: widget.onClose,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.scannerCard,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Pastikan barcode terlihat jelas dan tidak terpotong',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.softFill,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ScanFrameBox extends StatelessWidget {
  const _ScanFrameBox({required this.size, this.laserAnimation});

  final double size;
  final Animation<double>? laserAnimation;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CornerBracketsPainter(),
        child: laserAnimation == null
            ? const Center(child: _LaserLine())
            : AnimatedBuilder(
                animation: laserAnimation!,
                builder: (context, _) {
                  return Align(
                    alignment: Alignment(
                      0,
                      (laserAnimation!.value * 1.7) - 0.85,
                    ),
                    child: const _LaserLine(),
                  );
                },
              ),
      ),
    );
  }
}

class _LaserLine extends StatelessWidget {
  const _LaserLine();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 2,
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.white, blurRadius: 8)],
      ),
    );
  }
}

class _CornerBracketsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cornerLen = 40.0;
    const radius = 22.0;
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      // Top-left
      ..moveTo(0, cornerLen)
      ..lineTo(0, radius)
      ..quadraticBezierTo(0, 0, radius, 0)
      ..lineTo(cornerLen, 0)
      // Top-right
      ..moveTo(size.width - cornerLen, 0)
      ..lineTo(size.width - radius, 0)
      ..quadraticBezierTo(size.width, 0, size.width, radius)
      ..lineTo(size.width, cornerLen)
      // Bottom-left
      ..moveTo(0, size.height - cornerLen)
      ..lineTo(0, size.height - radius)
      ..quadraticBezierTo(0, size.height, radius, size.height)
      ..lineTo(cornerLen, size.height)
      // Bottom-right
      ..moveTo(size.width - cornerLen, size.height)
      ..lineTo(size.width - radius, size.height)
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width,
        size.height - radius,
      )
      ..lineTo(size.width, size.height - cornerLen);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LocationIssueView extends StatelessWidget {
  const _LocationIssueView({required this.viewModel, required this.onBack});

  final ScanViewModel viewModel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final rejection = viewModel.rejection;
    final message = rejection != null
        ? '${rejection.message}\n\n${rejection.guidance}'
        : (viewModel.feedbackMessage ?? 'Lokasi belum dapat diverifikasi.');

    String? settingsLabel;
    VoidCallback? settingsAction;
    if (rejection != null) {
      switch (rejection.reason) {
        case LocationRejectionReason.serviceDisabled:
          settingsLabel = 'Buka Pengaturan Lokasi';
          settingsAction = viewModel.openLocationSettings.execute;
        case LocationRejectionReason.permissionDeniedForever:
        case LocationRejectionReason.approximateOnly:
          settingsLabel = 'Buka Pengaturan Aplikasi';
          settingsAction = viewModel.openAppSettings.execute;
        case LocationRejectionReason.mockedFix:
        case LocationRejectionReason.mockLocationSwitchOn:
        case LocationRejectionReason.permissionDenied:
        case LocationRejectionReason.staleFix:
        case LocationRejectionReason.timeout:
        case LocationRejectionReason.unavailable:
          break;
      }
    }

    return _ScannerFeedbackOverlay(
      icon: const Icon(
        Icons.location_off_outlined,
        color: Colors.white,
        size: 26,
      ),
      title: 'Presensi Belum Dapat Dikirim',
      message: message,
      accentColor: AppColors.warningEnd,
      actionLabel: 'Coba Lagi',
      onAction: viewModel.retrySubmit,
      secondaryLabel: settingsLabel ?? 'Kembali',
      onSecondary: settingsAction ?? onBack,
    );
  }
}

class _ScannerFeedbackOverlay extends StatelessWidget {
  const _ScannerFeedbackOverlay({
    required this.icon,
    required this.title,
    required this.message,
    required this.accentColor,
    this.showProgress = false,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final Widget icon;
  final String title;
  final String message;
  final Color accentColor;
  final bool showProgress;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.scannerSurface,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.scannerFeedbackCard,
                borderRadius: BorderRadius.circular(23),
                border: Border.all(color: accentColor.withValues(alpha: 0.45)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(child: icon),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (message.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                message,
                                style: const TextStyle(
                                  color: AppColors.softFill,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (showProgress) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        minHeight: 5,
                        backgroundColor: Colors.white.withValues(alpha: 0.15),
                        valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                      ),
                    ),
                  ],
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 16),
                    ArsitaButton(label: actionLabel!, onPressed: onAction),
                  ],
                  if (secondaryLabel != null && onSecondary != null) ...[
                    const SizedBox(height: 10),
                    ArsitaButton(
                      label: secondaryLabel!,
                      variant: ArsitaButtonVariant.dismissSoft,
                      onPressed: onSecondary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
