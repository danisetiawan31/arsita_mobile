import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../config/app_foreground_notifier.dart';
import '../../../domain/models/location_verdict.dart';
import '../../../routing/routes.dart';
import '../../core/widgets/loading_view.dart';
import '../view_models/scan_viewmodel.dart';
import 'mobile_scanner_preview.dart';

/// Simulated QR attendance scan screen (demo builds only).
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
  @override
  void initState() {
    super.initState();
    widget.foregroundNotifier?.addListener(_onForegroundChanged);
  }

  void _onForegroundChanged() {
    if (widget.foregroundNotifier?.value == false) {
      widget.viewModel.cancelOnFocusLost();
    }
  }

  @override
  void dispose() {
    widget.foregroundNotifier?.removeListener(_onForegroundChanged);
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Chip(
              label: Text(
                'SIMULASI',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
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
                  isScanning: vm.phase == ScanPhase.scanning,
                  previewBuilder: widget.previewBuilder,
                  onPreviewRunning: vm.onPreviewRunning,
                  onCameraError: vm.onCameraError,
                );
              case ScanPhase.recognized:
                return const LoadingView(message: 'QR dikenali');
              case ScanPhase.submittingLocation:
                return const LoadingView(message: 'Memeriksa lokasi...');
              case ScanPhase.success:
                return _ScanResultCard(
                  icon: Icons.check_circle_outline,
                  title: 'Simulasi Berhasil',
                  message:
                      vm.successMessage ??
                      'Presensi simulasi berhasil (tidak tersimpan di server)',
                  isError: false,
                  primaryActionLabel: 'Kembali ke beranda',
                  onPrimaryAction: () => context.go(Routes.home),
                );
              case ScanPhase.locationIssue:
                return _LocationIssueView(viewModel: vm);
              case ScanPhase.cameraDenied:
                return _ScanResultCard(
                  icon: Icons.no_photography_outlined,
                  title: 'Izin Kamera Ditolak',
                  message:
                      'Izin kamera diperlukan untuk membuka pemindai QR. Buka Pengaturan aplikasi lalu aktifkan izin Kamera.',
                  isError: true,
                  primaryActionLabel: 'Buka Pengaturan Aplikasi',
                  onPrimaryAction: vm.openAppSettings.execute,
                  secondaryActionLabel: 'Coba Lagi',
                  onSecondaryAction: vm.restartScan,
                );
              case ScanPhase.cameraUnavailable:
                return _ScanResultCard(
                  icon: Icons.videocam_off_outlined,
                  title: 'Kamera Tidak Tersedia',
                  message:
                      'Kamera perangkat tidak dapat dibuka saat ini. Pastikan tidak ada aplikasi lain yang menggunakan kamera atau periksa izin aplikasi.',
                  isError: true,
                  primaryActionLabel: 'Buka Pengaturan Aplikasi',
                  onPrimaryAction: vm.openAppSettings.execute,
                  secondaryActionLabel: 'Coba Lagi',
                  onSecondaryAction: vm.restartScan,
                );
              case ScanPhase.cancelled:
                return _ScanResultCard(
                  icon: Icons.pause_circle_outline,
                  title: 'Pemindaian Dibatalkan',
                  message:
                      'Pemindaian dihentikan karena layar kehilangan fokus sebelum QR dikenali.',
                  isError: false,
                  primaryActionLabel: 'Pindai Ulang',
                  onPrimaryAction: vm.restartScan,
                );
            }
          },
        ),
      ),
    );
  }
}

class _CameraScanView extends StatelessWidget {
  const _CameraScanView({
    super.key,
    required this.isScanning,
    required this.previewBuilder,
    required this.onPreviewRunning,
    required this.onCameraError,
  });

  final bool isScanning;
  final QrScannerPreviewBuilder previewBuilder;
  final VoidCallback onPreviewRunning;
  final void Function(QrCameraError error) onCameraError;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        previewBuilder(
          context,
          onPreviewRunning: onPreviewRunning,
          onCameraError: onCameraError,
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'SIMULASI PEMINDAIAN QR',
                  style: TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isScanning ? 'Memindai QR...' : 'Menyiapkan kamera...',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LocationIssueView extends StatelessWidget {
  const _LocationIssueView({required this.viewModel});

  final ScanViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final rejection = viewModel.rejection;
    final message = rejection != null
        ? '${rejection.message}\n\n${rejection.guidance}'
        : (viewModel.submitErrorMessage ?? 'Lokasi belum dapat diverifikasi.');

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

    return _ScanResultCard(
      icon: Icons.location_off_outlined,
      title: 'Presensi Belum Dapat Dikirim',
      message: message,
      isError: true,
      primaryActionLabel: 'Coba Lagi',
      onPrimaryAction: viewModel.retrySubmit,
      secondaryActionLabel: settingsLabel,
      onSecondaryAction: settingsAction,
    );
  }
}

class _ScanResultCard extends StatelessWidget {
  const _ScanResultCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.isError,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool isError;
  final String primaryActionLabel;
  final VoidCallback onPrimaryAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = isError ? colors.error : colors.primary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: accent),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onPrimaryAction,
                child: Text(primaryActionLabel),
              ),
              if (secondaryActionLabel != null &&
                  onSecondaryAction != null) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: onSecondaryAction,
                  child: Text(secondaryActionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
