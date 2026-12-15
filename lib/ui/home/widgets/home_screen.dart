import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../config/app_foreground_notifier.dart';
import '../../../config/dependencies.dart';
import '../../../data/repositories/profile/profile_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_theme.dart';
import '../../core/widgets/arsita_button.dart';
import '../../core/widgets/arsita_card.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../../scan/view_models/scan_viewmodel.dart';
import '../../shell/arsita_shell.dart';
import '../view_models/home_viewmodel.dart';

/// Main attendance home screen (`Beranda`) inside [ArsitaShell].
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AppForegroundNotifier _foregroundNotifier;
  bool _wasInForeground = true;

  @override
  void initState() {
    super.initState();
    _foregroundNotifier = context.read<AppForegroundNotifier>();
    _wasInForeground = _foregroundNotifier.value;
    _foregroundNotifier.addListener(_onForegroundChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(widget.viewModel.load());
      }
    });
  }

  void _onForegroundChanged() {
    final inForeground = _foregroundNotifier.value;
    if (inForeground && !_wasInForeground && mounted) {
      unawaited(widget.viewModel.load(preserveStatusBanner: true));
    }
    _wasInForeground = inForeground;
  }

  Future<void> _openScanner() async {
    final outcome = await context.push<ScanScreenOutcome>(Routes.scan);
    if (mounted) {
      await widget.viewModel.handleScanOutcome(outcome);
    }
  }

  @override
  void dispose() {
    _foregroundNotifier.removeListener(_onForegroundChanged);
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = context.select<AppConfig, bool>(
      (config) => config.useFakeRepositories,
    );
    final profile = context.watch<ProfileRepository>().profile;
    final session = context.watch<SessionRepository>();
    final showLocationCheck = kDebugMode || isDemo;

    return ArsitaShell(
      userName: profile?.name ?? 'User',
      child: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final vm = widget.viewModel;
          if (vm.isLoading && vm.todayStatus == null) {
            return const LoadingView(message: 'Memuat data kehadiran...');
          }

          if (vm.errorMessage != null && vm.todayStatus == null) {
            return ErrorView(
              message: vm.errorMessage!,
              onRetry: () => vm.load(),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => vm.load(preserveStatusBanner: true),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 380),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (session.isExpiringSoon) ...[
                              const _NoticeBanner(
                                icon: Icons.access_time,
                                text:
                                    'Sesi login Anda akan berakhir kurang dari 24 jam. Silakan login ulang setelah keluar.',
                                isWarning: true,
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (vm.isOffline) ...[
                              const _NoticeBanner(
                                icon: Icons.wifi_off_outlined,
                                text:
                                    'Mode luring: sebagian data mungkin belum terbaru.',
                                isWarning: false,
                              ),
                              const SizedBox(height: 12),
                            ],
                            _HomeScanButton(
                              mode: vm.scanButtonMode,
                              cooldownSeconds: vm.cooldownSeconds,
                              onPressed: _openScanner,
                            ),
                            if (vm.showStatusCard) ...[
                              const SizedBox(height: 14),
                              _StatusCard(
                                kind: vm.statusKind,
                                message: vm.statusMessage,
                                hint: vm.statusHint,
                              ),
                            ],
                            const SizedBox(height: 14),
                            _AttendanceTilesBox(
                              jamMasuk: vm.jamMasuk,
                              jamPulang: vm.jamPulang,
                              nightShiftStartDate: vm.nightShiftStartDate,
                            ),
                            if (vm.dailyQuote != null) ...[
                              const SizedBox(height: 14),
                              _DailyQuoteCard(
                                greeting: vm.dailyQuote!.greeting,
                                quote: vm.dailyQuote!.quote,
                              ),
                            ],
                            if (showLocationCheck) ...[
                              const SizedBox(height: 14),
                              ArsitaButton(
                                label: 'Uji Integritas Lokasi',
                                variant: ArsitaButtonVariant.dismissSoft,
                                icon: const Icon(Icons.my_location_outlined),
                                onPressed: () =>
                                    context.go(Routes.locationCheck),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.text,
    required this.isWarning,
  });

  final IconData icon;
  final String text;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final bg = isWarning ? AppColors.amberCardBg : AppColors.softFill;
    final border = isWarning ? AppColors.warningEnd : AppColors.fieldBorder;
    final fg = isWarning ? AppColors.amberText : AppColors.mutedWarm;

    return ArsitaCard(
      backgroundColor: bg,
      borderColor: border,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeScanButton extends StatelessWidget {
  const _HomeScanButton({
    required this.mode,
    required this.cooldownSeconds,
    required this.onPressed,
  });

  final HomeScanButtonMode mode;
  final int cooldownSeconds;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    switch (mode) {
      case HomeScanButtonMode.ready:
        return ArsitaButton(
          label: 'Mulai Scan',
          height: 56,
          borderRadius: 18,
          flatColor: AppColors.scanStartGreen,
          icon: const Icon(Icons.qr_code_scanner),
          onPressed: onPressed,
        );
      case HomeScanButtonMode.retry:
        return ArsitaButton(
          label: 'Scan Lagi',
          height: 56,
          borderRadius: 18,
          variant: ArsitaButtonVariant.success,
          icon: const Icon(Icons.refresh),
          onPressed: onPressed,
        );
      case HomeScanButtonMode.cooldown:
        return ArsitaButton(
          label: 'Scan Lagi ($cooldownSeconds dtk)',
          height: 56,
          borderRadius: 18,
          flatColor: AppColors.disabledGrey,
          icon: const Icon(Icons.hourglass_bottom),
          onPressed: null,
        );
      case HomeScanButtonMode.complete:
        return const ArsitaButton(
          label: 'Presensi Lengkap',
          height: 48,
          borderRadius: 999,
          flatColor: AppColors.disabledGrey,
          fullWidth: false,
          icon: Icon(Icons.check_circle_outline),
          onPressed: null,
        );
    }
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.kind,
    required this.message,
    required this.hint,
  });

  final HomeStatusKind kind;
  final String message;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final isAmber = kind == HomeStatusKind.locationError;
    final (IconData iconData, Color tileColor) = switch (kind) {
      HomeStatusKind.idle => (Icons.qr_code_2, AppColors.primary),
      HomeStatusKind.success => (
        Icons.check_circle_outline,
        AppColors.successStart,
      ),
      HomeStatusKind.locationError => (
        Icons.location_off_outlined,
        AppColors.amberText,
      ),
      HomeStatusKind.deviceError => (
        Icons.phone_android_outlined,
        AppColors.destructiveStart,
      ),
      HomeStatusKind.otherError => (
        Icons.error_outline,
        AppColors.destructiveStart,
      ),
      HomeStatusKind.stopped => (
        Icons.stop_circle_outlined,
        AppColors.mutedWarm,
      ),
      HomeStatusKind.cooldown => (Icons.schedule, AppColors.warningStart),
    };

    return ArsitaCard(
      backgroundColor: isAmber ? AppColors.amberCardBg : null,
      borderColor: isAmber ? AppColors.warningEnd : AppColors.softBorder,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: tileColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(iconData, color: tileColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: isAmber ? AppColors.amberText : AppColors.bodyInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  hint,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isAmber ? AppColors.amberText : AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceTilesBox extends StatelessWidget {
  const _AttendanceTilesBox({
    required this.jamMasuk,
    required this.jamPulang,
    this.nightShiftStartDate,
  });

  final String? jamMasuk;
  final String? jamPulang;
  final String? nightShiftStartDate;

  @override
  Widget build(BuildContext context) {
    return ArsitaCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _TimeTile(
                  label: 'Jam Masuk',
                  value: jamMasuk ?? 'Belum presensi',
                  icon: FontAwesomeIcons.rightToBracket,
                  iconColor: AppColors.successStart,
                  iconBg: AppColors.masukTileBg,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TimeTile(
                  label: 'Jam Pulang',
                  value: jamPulang ?? 'Belum presensi',
                  icon: FontAwesomeIcons.rightFromBracket,
                  iconColor: AppColors.incompleteStart,
                  iconBg: AppColors.pulangTileBg,
                ),
              ),
            ],
          ),
          if (nightShiftStartDate != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.softFill,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Shift malam dari $nightShiftStartDate',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceWarm,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.softBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: FaIcon(icon, color: iconColor, size: 14)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.mutedText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyQuoteCard extends StatelessWidget {
  const _DailyQuoteCard({required this.greeting, required this.quote});

  final String greeting;
  final String quote;

  @override
  Widget build(BuildContext context) {
    final ext =
        Theme.of(context).extension<ArsitaTheme>() ?? ArsitaTheme.standard;

    return ArsitaCard(
      gradient: ext.quoteGradient,
      borderColor: AppColors.quoteBorder,
      radius: 19,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            greeting,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '"$quote"',
            style: const TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: AppColors.quoteText,
            ),
          ),
        ],
      ),
    );
  }
}
