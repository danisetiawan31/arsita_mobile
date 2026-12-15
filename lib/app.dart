import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'config/app_foreground_notifier.dart';
import 'config/dependencies.dart';
import 'data/repositories/integrity/integrity_repository.dart';
import 'data/repositories/profile/profile_repository.dart';
import 'data/repositories/session/session_repository.dart';
import 'domain/use_cases/verify_integrity_use_case.dart';
import 'routing/router.dart';
import 'ui/core/themes/app_theme.dart';
import 'ui/core/widgets/demo_banner.dart';
import 'ui/core/widgets/error_view.dart';

/// Root widget configuring Material 3 light theme, Indonesian localization, and routing.
class ArsitaApp extends StatefulWidget {
  const ArsitaApp({super.key, this.router});

  /// Optional router override for tests.
  final GoRouter? router;

  @override
  State<ArsitaApp> createState() => _ArsitaAppState();
}

class _ArsitaAppState extends State<ArsitaApp> {
  late final GlobalKey<NavigatorState> _navigatorKey;
  GoRouter? _router;
  late final bool _ownsRouter;
  late final IntegrityRepository _integrityRepository;
  late final AppForegroundNotifier _foregroundNotifier;
  late final VerifyIntegrityUseCase _verifyIntegrityUseCase;
  SessionRepository? _sessionRepository;
  ProfileRepository? _profileRepository;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _navigatorKey = GlobalKey<NavigatorState>();
    _ownsRouter = widget.router == null;
    final config = context.read<AppConfig>();
    final isDemo = config.useFakeRepositories;
    _foregroundNotifier = context.read<AppForegroundNotifier>();
    _verifyIntegrityUseCase = context.read<VerifyIntegrityUseCase>();
    _integrityRepository = context.read<IntegrityRepository>();
    _integrityRepository.addListener(_onIntegrityChanged);

    if (config.hasValidServerUrl) {
      final sessionRepository = context.read<SessionRepository>();
      _sessionRepository = sessionRepository;
      _profileRepository = context.read<ProfileRepository>();
      sessionRepository.addListener(_onSessionChanged);
      if (sessionRepository.status == SessionStatus.unknown) {
        unawaited(sessionRepository.restoreSession());
      }
      _router =
          widget.router ??
          createRouter(
            navigatorKey: _navigatorKey,
            integrityRepository: _integrityRepository,
            sessionRepository: sessionRepository,
            enableDebugRoutes: kDebugMode || isDemo,
          );
    }

    _lifecycleListener = AppLifecycleListener(
      onResume: _onAppResume,
      onInactive: _onFocusLost,
      onHide: _onFocusLost,
      onPause: _onFocusLost,
    );
  }

  void _onIntegrityChanged() {
    if (_integrityRepository.status == IntegrityStatus.blocked) {
      _dismissImperativeDialogs();
    }
  }

  void _onSessionChanged() {
    final status = _sessionRepository?.status;
    if (status == SessionStatus.signedOut) {
      _profileRepository?.clear();
      _dismissImperativeDialogs();
    }
  }

  void _dismissImperativeDialogs() {
    final nav = _ownsRouter
        ? _navigatorKey.currentState
        : _router?.routerDelegate.navigatorKey.currentState;
    nav?.popUntil((route) => route.settings is Page);
  }

  void _onFocusLost() {
    _foregroundNotifier.value = false;
  }

  void _onAppResume() {
    _foregroundNotifier.value = true;
    _verifyIntegrityUseCase.checkOnResume();
  }

  @override
  void dispose() {
    _integrityRepository.removeListener(_onIntegrityChanged);
    _sessionRepository?.removeListener(_onSessionChanged);
    _lifecycleListener.dispose();
    if (_ownsRouter) {
      _router?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfig>();
    final isDemo = config.useFakeRepositories;

    if (!config.hasValidServerUrl) {
      return MaterialApp(
        title: 'ARSITA',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('id', 'ID'), Locale('id')],
        locale: const Locale('id', 'ID'),
        home: Scaffold(
          body: SafeArea(
            child: ErrorView(
              message:
                  config.configErrorMessage ??
                  'Konfigurasi server tidak valid.',
            ),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'ARSITA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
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
