import 'package:flutter/material.dart';

import '../../core/widgets/loading_view.dart';
import '../view_models/location_gate_viewmodel.dart';

/// Startup gate screen shown while verifying device location integrity.
class CheckingScreen extends StatefulWidget {
  const CheckingScreen({super.key, required this.viewModel});

  final LocationGateViewModel viewModel;

  @override
  State<CheckingScreen> createState() => _CheckingScreenState();
}

class _CheckingScreenState extends State<CheckingScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.startLaunchCheck.execute();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([
              widget.viewModel,
              widget.viewModel.startLaunchCheck,
              widget.viewModel.confirmPermissionExplanation,
            ]),
            builder: (context, _) {
              if (widget.viewModel.needsPermissionExplanation) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 56,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Izin Lokasi Diperlukan',
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'ARSITA memerlukan izin akses lokasi presisi untuk memverifikasi perangkat dan memastikan presensi dilakukan tanpa aplikasi lokasi tiruan.',
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: widget
                                .viewModel
                                .confirmPermissionExplanation
                                .execute,
                            child: const Text('Lanjutkan'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return const LoadingView(message: 'Memeriksa perangkat...');
            },
          ),
        ),
      ),
    );
  }
}
