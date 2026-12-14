import 'package:flutter/material.dart';

import '../../../domain/models/device_signals.dart';
import '../../../domain/models/location_fix.dart';
import '../../../domain/models/location_verdict.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../view_models/location_check_viewmodel.dart';

/// Diagnostic screen (debug/demo builds only) to test location integrity on devices.
class LocationCheckScreen extends StatefulWidget {
  const LocationCheckScreen({super.key, required this.viewModel});

  final LocationCheckViewModel viewModel;

  @override
  State<LocationCheckScreen> createState() => _LocationCheckScreenState();
}

class _LocationCheckScreenState extends State<LocationCheckScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.checkLocation.execute(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Uji Integritas Lokasi')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            widget.viewModel,
            widget.viewModel.checkLocation,
          ]),
          builder: (context, _) {
            final command = widget.viewModel.checkLocation;
            if (command.running) {
              return const LoadingView(
                message: 'Memeriksa lokasi dan sinyal perangkat...',
              );
            }

            if (command.error) {
              return ErrorView(
                message: 'Gagal memeriksa integritas lokasi.',
                onRetry: () => widget.viewModel.checkLocation.execute(true),
              );
            }

            final verdict = widget.viewModel.verdict;
            if (verdict == null) {
              return const LoadingView(message: 'Menyiapkan pemeriksaan...');
            }

            return _VerdictBody(verdict: verdict, viewModel: widget.viewModel);
          },
        ),
      ),
    );
  }
}

class _VerdictBody extends StatelessWidget {
  const _VerdictBody({required this.verdict, required this.viewModel});

  final LocationVerdict verdict;
  final LocationCheckViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final fix = verdict.fix;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _VerdictCard(verdict: verdict, viewModel: viewModel),
        if (fix != null) ...[
          const SizedBox(height: 12),
          _LocationFixCard(fix: fix),
        ],
        const SizedBox(height: 12),
        _DeviceSignalsCard(signals: verdict.signals),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => viewModel.checkLocation.execute(true),
          icon: const Icon(Icons.refresh),
          label: const Text('Periksa Ulang'),
        ),
      ],
    );
  }
}

class _VerdictCard extends StatelessWidget {
  const _VerdictCard({required this.verdict, required this.viewModel});

  final LocationVerdict verdict;
  final LocationCheckViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    switch (verdict) {
      case LocationVerdictOk(:final message):
        return Card(
          color: colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      color: colors.onPrimaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Lokasi Diterima',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        );
      case LocationVerdictRejected(
        :final reason,
        :final message,
        :final guidance,
      ):
        return Card(
          color: colors.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.gpp_bad_outlined,
                      color: colors.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Lokasi Ditolak',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onErrorContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  guidance,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 12),
                _buildActionButton(reason),
              ],
            ),
          ),
        );
    }
  }

  Widget _buildActionButton(LocationRejectionReason reason) {
    switch (reason) {
      case LocationRejectionReason.serviceDisabled:
        return OutlinedButton.icon(
          onPressed: viewModel.openLocationSettings.execute,
          icon: const Icon(Icons.location_on_outlined),
          label: const Text('Buka Pengaturan Lokasi'),
        );
      case LocationRejectionReason.permissionDeniedForever:
      case LocationRejectionReason.approximateOnly:
        return OutlinedButton.icon(
          onPressed: viewModel.openAppSettings.execute,
          icon: const Icon(Icons.settings_outlined),
          label: const Text('Buka Pengaturan Aplikasi'),
        );
      case LocationRejectionReason.mockedFix:
      case LocationRejectionReason.mockLocationSwitchOn:
      case LocationRejectionReason.permissionDenied:
      case LocationRejectionReason.staleFix:
      case LocationRejectionReason.timeout:
      case LocationRejectionReason.unavailable:
        return const SizedBox.shrink();
    }
  }
}

class _LocationFixCard extends StatelessWidget {
  const _LocationFixCard({required this.fix});

  final LocationFix fix;

  @override
  Widget build(BuildContext context) {
    final localTime = fix.timestamp.toLocal();
    final formattedTime =
        '${localTime.hour.toString().padLeft(2, '0')}:'
        '${localTime.minute.toString().padLeft(2, '0')}:'
        '${localTime.second.toString().padLeft(2, '0')}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Detail Titik Lokasi',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            _DetailRow(
              label: 'Koordinat',
              value:
                  '${fix.latitude.toStringAsFixed(6)}, '
                  '${fix.longitude.toStringAsFixed(6)}',
            ),
            _DetailRow(
              label: 'Akurasi',
              value: '${fix.accuracyMeters.toStringAsFixed(1)} m',
            ),
            _DetailRow(label: 'Sampel segar', value: '${fix.sampleCount}'),
            _DetailRow(
              label: 'Lokasi tiruan (isMocked)',
              value: fix.isMocked ? 'Ya' : 'Tidak',
            ),
            _DetailRow(label: 'Waktu titik', value: formattedTime),
          ],
        ),
      ),
    );
  }
}

class _DeviceSignalsCard extends StatelessWidget {
  const _DeviceSignalsCard({required this.signals});

  final DeviceSignals signals;

  String _formatBool(bool? value) {
    if (value == null) return 'Tidak diketahui';
    return value ? 'Aktif' : 'Nonaktif';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sinyal Perangkat',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            _DetailRow(
              label: 'Opsi pengembang',
              value: _formatBool(signals.developerOptions),
            ),
            _DetailRow(
              label: 'USB debugging (ADB)',
              value: _formatBool(signals.adbEnabled),
            ),
            _DetailRow(
              label: 'Sakelar lokasi tiruan (API 21-22)',
              value: _formatBool(signals.mockLocationSwitch),
            ),
            _DetailRow(
              label: 'Versi SDK Android',
              value: signals.sdkInt != null
                  ? 'API ${signals.sdkInt}'
                  : 'Tidak diketahui',
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
