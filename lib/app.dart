import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'config/dependencies.dart';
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

  @override
  void initState() {
    super.initState();
    _ownsRouter = widget.router == null;
    _router = widget.router ?? createRouter();
  }

  @override
  void dispose() {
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
