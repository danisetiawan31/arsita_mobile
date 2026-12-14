import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../config/app_foreground_notifier.dart';
import '../data/repositories/integrity/integrity_repository.dart';
import '../ui/core/widgets/error_view.dart';
import '../ui/home/widgets/home_screen.dart';
import '../ui/location_check/view_models/location_check_viewmodel.dart';
import '../ui/location_check/widgets/location_check_screen.dart';
import '../ui/location_gate/view_models/location_gate_viewmodel.dart';
import '../ui/location_gate/widgets/checking_screen.dart';
import '../ui/location_gate/widgets/location_blocked_screen.dart';
import '../ui/scan/view_models/scan_viewmodel.dart';
import '../ui/scan/widgets/mobile_scanner_preview.dart';
import '../ui/scan/widgets/scan_screen.dart';
import 'routes.dart';

/// Builds the application [GoRouter] once for [ArsitaApp] state.
GoRouter createRouter({
  required IntegrityRepository integrityRepository,
  String initialLocation = Routes.checking,
  bool enableDebugRoutes = true,
  bool enableScanSimulator = true,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: integrityRepository,
    redirect: (context, state) {
      final location = state.matchedLocation;
      switch (integrityRepository.status) {
        case IntegrityStatus.checking:
          return location == Routes.checking ? null : Routes.checking;
        case IntegrityStatus.blocked:
          return location == Routes.blocked ? null : Routes.blocked;
        case IntegrityStatus.allowed:
          if (location == Routes.checking || location == Routes.blocked) {
            return Routes.home;
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: Routes.checking,
        builder: (context, state) {
          final viewModel = LocationGateViewModel(
            verifyIntegrityUseCase: context.read(),
            integrityRepository: context.read(),
          );
          return CheckingScreen(viewModel: viewModel);
        },
      ),
      GoRoute(
        path: Routes.blocked,
        builder: (context, state) {
          final viewModel = LocationGateViewModel(
            verifyIntegrityUseCase: context.read(),
            integrityRepository: context.read(),
          );
          return LocationBlockedScreen(viewModel: viewModel);
        },
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeScreen(),
        routes: [
          if (enableScanSimulator)
            GoRoute(
              path: Routes.scanRelative,
              builder: (context, state) {
                final viewModel = ScanViewModel(
                  qrCaptureService: context.read(),
                  submitAttendanceUseCase: context.read(),
                  locationRepository: context.read(),
                );
                return ScanScreen(
                  viewModel: viewModel,
                  previewBuilder: context.read<QrScannerPreviewBuilder>(),
                  foregroundNotifier: context.read<AppForegroundNotifier>(),
                );
              },
            ),
          if (enableDebugRoutes)
            GoRoute(
              path: Routes.locationCheckRelative,
              builder: (context, state) {
                final viewModel = LocationCheckViewModel(
                  checkLocationUseCase: context.read(),
                  locationRepository: context.read(),
                );
                return LocationCheckScreen(viewModel: viewModel);
              },
            ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: ErrorView(
        message: 'Halaman tidak ditemukan.',
        retryLabel: 'Kembali ke beranda',
        onRetry: () => context.go(Routes.home),
      ),
    ),
  );
}
