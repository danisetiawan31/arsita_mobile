import 'package:flutter/material.dart';

import '../view_models/location_gate_viewmodel.dart';

/// Full-screen warning shown when mocked location or Android 5.x mock switch is detected.
class LocationBlockedScreen extends StatelessWidget {
  const LocationBlockedScreen({super.key, required this.viewModel});

  final LocationGateViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([
              viewModel.integrity,
              viewModel.recheck,
            ]),
            builder: (context, _) {
              final integrity = viewModel.integrity;
              final isBusy =
                  integrity.isRechecking || viewModel.recheck.running;
              final detail = integrity.blockDetail;

              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.gpp_bad_outlined,
                          size: 64,
                          color: colors.error,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Lokasi tiruan terdeteksi',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Jangan gunakan aplikasi Fake GPS atau lokasi tiruan apa pun. Matikan aplikasi tersebut, lalu tekan Periksa ulang.',
                          style: theme.textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                        if (integrity.needsAndroid5MockSwitchHint) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Pada Android 5.x, buka Pengaturan > Opsi pengembang lalu matikan opsi "Izinkan lokasi tiruan".',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        if (detail != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.errorContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              detail,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onErrorContainer,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: isBusy ? null : viewModel.recheck.execute,
                          icon: isBusy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh),
                          label: Text(
                            isBusy ? 'Memeriksa...' : 'Periksa ulang',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
