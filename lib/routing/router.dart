import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/core/widgets/error_view.dart';
import '../ui/home/widgets/home_screen.dart';
import 'routes.dart';

/// Builds the application [GoRouter] once for [ArsitaApp] state.
GoRouter createRouter({String initialLocation = Routes.home}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeScreen(),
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
