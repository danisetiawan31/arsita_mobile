import 'dart:async';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../routing/routes.dart';
import '../../utils/wib_time.dart';
import '../core/themes/app_colors.dart';

/// Shared application shell wrapping [child] with the ARSITA header and 5-item bottom navigation.
class ArsitaShell extends StatelessWidget {
  const ArsitaShell({super.key, required this.child, this.userName = 'User'});

  final Widget child;
  final String userName;

  @override
  Widget build(BuildContext context) {
    final serverClock = context.watch<ServerClock>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _ShellHeader(userName: userName, serverClock: serverClock),
          Expanded(child: child),
          const _ShellBottomNav(),
        ],
      ),
    );
  }
}

class _ShellHeader extends StatefulWidget {
  const _ShellHeader({required this.userName, required this.serverClock});

  final String userName;
  final ServerClock serverClock;

  @override
  State<_ShellHeader> createState() => _ShellHeaderState();
}

class _ShellHeaderState extends State<_ShellHeader> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nowInstant = widget.serverClock.now();
    final formattedClock = WibTime.formatHeaderDateTime(nowInstant);
    final displayName = widget.userName.trim().isEmpty
        ? 'User'
        : widget.userName.trim();

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.headerNavBase,
        image: DecorationImage(
          image: AssetImage('assets/images/bg-arsita.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            AppColors.headerNavBase,
            BlendMode.multiply,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surfaceCream, width: 2),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primaryDark,
                    border: Border.all(color: AppColors.avatarBorder, width: 2),
                  ),
                  child: const Center(
                    child: FaIcon(
                      FontAwesomeIcons.user,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const FaIcon(
                                  FontAwesomeIcons.clock,
                                  color: Colors.white,
                                  size: 11,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    formattedClock,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'WIB',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItemSpec {
  const _NavItemSpec({
    required this.label,
    required this.icon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final String route;
}

const List<_NavItemSpec> _navItems = [
  _NavItemSpec(
    label: 'Riwayat',
    icon: FontAwesomeIcons.calendarDays,
    route: Routes.riwayat,
  ),
  _NavItemSpec(
    label: 'Jadwal',
    icon: FontAwesomeIcons.calendarCheck,
    route: Routes.jadwal,
  ),
  _NavItemSpec(
    label: 'Akun',
    icon: FontAwesomeIcons.circleUser,
    route: Routes.akun,
  ),
  _NavItemSpec(
    label: 'Pengajuan',
    icon: FontAwesomeIcons.filePen,
    route: Routes.pengajuan,
  ),
  _NavItemSpec(
    label: 'Slip Gaji',
    icon: FontAwesomeIcons.fileInvoiceDollar,
    route: Routes.slipGaji,
  ),
];

class _ShellBottomNav extends StatelessWidget {
  const _ShellBottomNav();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.headerNavBase,
        image: DecorationImage(
          image: AssetImage('assets/images/bg-arsita.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            AppColors.headerNavBase,
            BlendMode.multiply,
          ),
        ),
        border: Border(top: BorderSide(color: AppColors.navDivider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: _navItems
              .map((item) => Expanded(child: _NavButton(item: item)))
              .toList(),
        ),
      ),
    );
  }
}

class _NavButton extends StatefulWidget {
  const _NavButton({required this.item});

  final _NavItemSpec item;

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.item.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () => context.go(widget.item.route),
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 80),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FaIcon(widget.item.icon, color: Colors.white, size: 18),
                  const SizedBox(height: 3),
                  Text(
                    widget.item.label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
