import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'config/app_foreground_notifier.dart';
import 'config/dependencies.dart';
import 'data/repositories/integrity/integrity_repository.dart';
import 'domain/use_cases/verify_integrity_use_case.dart';
import 'routing/router.dart';
import 'ui/core/themes/app_theme.dart';
import 'ui/core/widgets/demo_banner.dart';

/// Root widget configuring Material 3 theming, Indonesian localization, and routing.
class ArsitaApp extends StatefulWidget {
  const ArsitaApp({super.key, this.router});

  /// Optional router override for tests.
  final GoRouter? router;

  @override
  State<ArsitaApp> createState() => _ArsitaAppState();
}

class _ArsitaAppState extends State<ArsitaApp> {
  late final GoRouter _router;
  late final bool _ownsRouter;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _ownsRouter = widget.router == null;
    final isDemo = context.read<AppConfig>().useFakeRepositories;
    final integrityRepository = context.read<IntegrityRepository>();
    _router =
        widget.router ??
        createRouter(
          integrityRepository: integrityRepository,
          enableDebugRoutes: kDebugMode || isDemo,
          enableScanSimulator: isDemo,
        );
    _lifecycleListener = AppLifecycleListener(
      onResume: _onAppResume,
      onInactive: _onFocusLost,
      onHide: _onFocusLost,
      onPause: _onFocusLost,
    );
  }

  void _onFocusLost() {
    context.read<AppForegroundNotifier>().value = false;
  }

  void _onAppResume() {
    context.read<AppForegroundNotifier>().value = true;
    context.read<VerifyIntegrityUseCase>().checkOnResume();
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    if (_ownsRouter) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = context.select<AppConfig, bool>(
      (config) => config.useFakeRepositories,
    );

    return MaterialApp.router(
      title: 'ARSITA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('id', 'ID'), Locale('id')],
      locale: const Locale('id', 'ID'),
      routerConfig: _router,
      builder: (context, child) {
        return DemoBanner(
          isDemo: isDemo,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
