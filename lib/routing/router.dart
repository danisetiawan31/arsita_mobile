import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../config/app_foreground_notifier.dart';
import '../data/repositories/integrity/integrity_repository.dart';
import '../data/repositories/session/session_repository.dart';
import '../ui/account/widgets/account_overlay.dart';
import '../ui/core/themes/app_colors.dart';
import '../ui/core/widgets/error_view.dart';
import '../ui/core/widgets/loading_view.dart';
import '../ui/home/view_models/home_viewmodel.dart';
import '../ui/home/widgets/home_screen.dart';
import '../ui/location_check/view_models/location_check_viewmodel.dart';
import '../ui/location_check/widgets/location_check_screen.dart';
import '../ui/location_gate/view_models/location_gate_viewmodel.dart';
import '../ui/location_gate/widgets/checking_screen.dart';
import '../ui/location_gate/widgets/location_blocked_screen.dart';
import '../ui/login/view_models/login_viewmodel.dart';
import '../ui/login/widgets/login_screen.dart';
import '../ui/scan/view_models/scan_viewmodel.dart';
import '../ui/scan/widgets/mobile_scanner_preview.dart';
import '../ui/scan/widgets/scan_screen.dart';
import '../ui/shell/placeholder_overlay_screen.dart';
import 'routes.dart';

/// Builds a non-opaque modal overlay page over the home shell so router
/// redirects (such as the location integrity gate) automatically cover it.
Page<void> buildArsitaOverlayPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    opaque: false,
    barrierDismissible: true,
    barrierColor: AppColors.scrim,
    barrierLabel: 'Tutup',
    transitionDuration: const Duration(milliseconds: 160),
    reverseTransitionDuration: const Duration(milliseconds: 140),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

/// Keeps a route-scoped ViewModel alive across GoRouter rebuilds while the
/// route stays on the stack; the child screen remains responsible for disposal.
class _RouteViewModelHost<T> extends StatefulWidget {
  const _RouteViewModelHost({
    super.key,
    required this.create,
    required this.builder,
  });

  final T Function(BuildContext context) create;
  final Widget Function(BuildContext context, T viewModel) builder;

  @override
  State<_RouteViewModelHost<T>> createState() => _RouteViewModelHostState<T>();
}

class _RouteViewModelHostState<T> extends State<_RouteViewModelHost<T>> {
  late final T _viewModel;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _viewModel = widget.create(context);
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _viewModel);
}

/// Builds the application [GoRouter] once for [ArsitaApp] state.
///
/// Redirect order: location integrity gate first, then authentication session.
GoRouter createRouter({
  required IntegrityRepository integrityRepository,
  required SessionRepository sessionRepository,
  GlobalKey<NavigatorState>? navigatorKey,
  String initialLocation = Routes.checking,
  bool enableDebugRoutes = true,
}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: initialLocation,
    refreshListenable: Listenable.merge([
      integrityRepository,
      sessionRepository,
    ]),
    redirect: (context, state) {
      final location = state.matchedLocation;

      // 1. Integrity gate overrides everything.
      switch (integrityRepository.status) {
        case IntegrityStatus.checking:
          return location == Routes.checking ? null : Routes.checking;
        case IntegrityStatus.blocked:
          return location == Routes.blocked ? null : Routes.blocked;
        case IntegrityStatus.allowed:
          break;
      }

      // 2. Session gate.
      switch (sessionRepository.status) {
        case SessionStatus.unknown:
          return location == Routes.restoring ? null : Routes.restoring;
        case SessionStatus.signedOut:
          return location == Routes.login ? null : Routes.login;
        case SessionStatus.signedIn:
          if (location == Routes.checking ||
              location == Routes.blocked ||
              location == Routes.restoring ||
              location == Routes.login) {
            return Routes.home;
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: Routes.checking,
        builder: (context, state) => _RouteViewModelHost<LocationGateViewModel>(
          key: state.pageKey,
          create: (ctx) => LocationGateViewModel(
            verifyIntegrityUseCase: ctx.read(),
            integrityRepository: ctx.read(),
          ),
          builder: (_, vm) => CheckingScreen(viewModel: vm),
        ),
      ),
      GoRoute(
        path: Routes.blocked,
        builder: (context, state) => _RouteViewModelHost<LocationGateViewModel>(
          key: state.pageKey,
          create: (ctx) => LocationGateViewModel(
            verifyIntegrityUseCase: ctx.read(),
            integrityRepository: ctx.read(),
          ),
          builder: (_, vm) => LocationBlockedScreen(viewModel: vm),
        ),
      ),
      GoRoute(
        path: Routes.restoring,
        builder: (context, state) => const Scaffold(
          body: SafeArea(child: LoadingView(message: 'Memeriksa sesi...')),
        ),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) => _RouteViewModelHost<LoginViewModel>(
          key: state.pageKey,
          create: (ctx) => LoginViewModel(sessionRepository: ctx.read()),
          builder: (_, vm) => LoginScreen(viewModel: vm),
        ),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) => _RouteViewModelHost<HomeViewModel>(
          key: state.pageKey,
          create: (ctx) => HomeViewModel(
            attendanceRepository: ctx.read(),
            profileRepository: ctx.read(),
            sessionRepository: ctx.read(),
            serverClock: ctx.read(),
          ),
          builder: (_, vm) => HomeScreen(viewModel: vm),
        ),
        routes: [
          GoRoute(
            path: Routes.scanRelative,
            builder: (context, state) => _RouteViewModelHost<ScanViewModel>(
              key: state.pageKey,
              create: (ctx) => ScanViewModel(
                qrCaptureService: ctx.read(),
                submitAttendanceUseCase: ctx.read(),
                locationRepository: ctx.read(),
              ),
              builder: (ctx, vm) => ScanScreen(
                viewModel: vm,
                previewBuilder: ctx.read<QrScannerPreviewBuilder>(),
                foregroundNotifier: ctx.read<AppForegroundNotifier>(),
              ),
            ),
          ),
          if (enableDebugRoutes)
            GoRoute(
              path: Routes.locationCheckRelative,
              builder: (context, state) =>
                  _RouteViewModelHost<LocationCheckViewModel>(
                    key: state.pageKey,
                    create: (ctx) => LocationCheckViewModel(
                      checkLocationUseCase: ctx.read(),
                      locationRepository: ctx.read(),
                    ),
                    builder: (_, vm) => LocationCheckScreen(viewModel: vm),
                  ),
            ),
          GoRoute(
            path: Routes.riwayatRelative,
            pageBuilder: (context, state) => buildArsitaOverlayPage(
              key: state.pageKey,
              child: const PlaceholderOverlayScreen(title: 'Riwayat Presensi'),
            ),
          ),
          GoRoute(
            path: Routes.jadwalRelative,
            pageBuilder: (context, state) => buildArsitaOverlayPage(
              key: state.pageKey,
              child: const PlaceholderOverlayScreen(title: 'Jadwal Kerja'),
            ),
          ),
          GoRoute(
            path: Routes.akunRelative,
            pageBuilder: (context, state) => buildArsitaOverlayPage(
              key: state.pageKey,
              child: const AccountOverlay(),
            ),
          ),
          GoRoute(
            path: Routes.pengajuanRelative,
            pageBuilder: (context, state) => buildArsitaOverlayPage(
              key: state.pageKey,
              child: const PlaceholderOverlayScreen(title: 'Pengajuan'),
            ),
          ),
          GoRoute(
            path: Routes.slipGajiRelative,
            pageBuilder: (context, state) => buildArsitaOverlayPage(
              key: state.pageKey,
              child: const PlaceholderOverlayScreen(title: 'Slip Gaji'),
            ),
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
