import 'package:flutter/material.dart';

import '../../core/themes/app_colors.dart';
import '../../core/widgets/arsita_button.dart';
import '../../core/widgets/arsita_card.dart';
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
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: ArsitaCard(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: const BoxDecoration(
                                color: AppColors.softFill,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.location_on_outlined,
                                size: 34,
                                color: AppColors.primary,
                              ),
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
                            const SizedBox(height: 22),
                            ArsitaButton(
                              label: 'Lanjutkan',
                              onPressed: widget
                                  .viewModel
                                  .confirmPermissionExplanation
                                  .execute,
                            ),
                          ],
                        ),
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
