import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../config/dependencies.dart';
import '../../../routing/routes.dart';

/// Placeholder home screen for the Phase 1 skeleton.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDemo = context.select<AppConfig, bool>(
      (config) => config.useFakeRepositories,
    );
    final showLocationCheck = kDebugMode || isDemo;

    return Scaffold(
      appBar: AppBar(title: const Text('ARSITA')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_hospital_outlined,
                  size: 56,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Beranda ARSITA',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Kerangka awal aplikasi siap digunakan.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (isDemo) ...[
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => context.go(Routes.scan),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan QR'),
                  ),
                ],
                if (showLocationCheck) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.go(Routes.locationCheck),
                    icon: const Icon(Icons.my_location_outlined),
                    label: const Text('Uji Integritas Lokasi'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
