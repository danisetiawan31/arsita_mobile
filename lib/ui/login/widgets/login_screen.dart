import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/themes/app_colors.dart';
import '../../core/themes/app_theme.dart';
import '../../core/widgets/arsita_card.dart';
import '../../core/widgets/arsita_toast.dart';
import '../view_models/login_viewmodel.dart';

/// 6-digit PIN sign-in screen matching `.agents/Design/01-login/pin-login.md`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.viewModel});

  final LoginViewModel viewModel;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _toastShownForSuccess = false;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onVmChanged);
  }

  void _onVmChanged() {
    if (widget.viewModel.loginSuccess && !_toastShownForSuccess && mounted) {
      _toastShownForSuccess = true;
      showArsitaToast(
        context,
        message: 'Login Berhasil — Selamat datang',
        kind: ArsitaToastKind.success,
      );
    } else if (!widget.viewModel.loginSuccess) {
      _toastShownForSuccess = false;
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onVmChanged);
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ext =
        Theme.of(context).extension<ArsitaTheme>() ?? ArsitaTheme.standard;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bg-arsita.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: AppColors.softFill),
          ),
          ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 366),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/logo-arsita.png',
                        width: 88,
                        height: 88,
                        errorBuilder: (_, _, _) => const SizedBox(height: 88),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                          boxShadow: ext.dialogShadow,
                        ),
                        child: ListenableBuilder(
                          listenable: widget.viewModel,
                          builder: (context, _) {
                            final vm = widget.viewModel;
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: AppColors.loginBadgeGradient,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'ARSITA',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Absensi Pegawai RSUP Dr. Sitanala',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.loginSubtitle,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Masukkan PIN',
                                  style: TextStyle(
                                    color: AppColors.loginPrompt,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _PinDotsField(filledCount: vm.pin.length),
                                if (vm.isSubmitting) ...[
                                  const SizedBox(height: 12),
                                  const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColors.loginLoader,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Memproses...',
                                        style: TextStyle(
                                          color: AppColors.loginPrompt,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (vm.errorMessage != null) ...[
                                  const SizedBox(height: 12),
                                  _LoginErrorCard(
                                    title: vm.errorTitle ?? 'Login Gagal',
                                    message: vm.errorMessage!,
                                    boundDeviceId: vm.boundDeviceId,
                                    lockoutSeconds: vm.lockoutSecondsRemaining,
                                  ),
                                ],
                                const SizedBox(height: 16),
                                _PinKeypad(
                                  disabled: vm.isKeypadDisabled,
                                  onDigit: (d) {
                                    HapticFeedback.selectionClick();
                                    vm.appendDigit(d);
                                  },
                                  onBackspace: () {
                                    HapticFeedback.selectionClick();
                                    vm.backspace();
                                  },
                                  onClear: () {
                                    HapticFeedback.selectionClick();
                                    vm.clearPin();
                                  },
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PinDotsField extends StatelessWidget {
  const _PinDotsField({required this.filledCount});

  final int filledCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'PIN $filledCount dari ${LoginViewModel.pinLength} digit',
      child: Container(
        width: double.infinity,
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.loginFieldBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.loginFieldBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(LoginViewModel.pinLength, (index) {
            final filled = index < filledCount;
            return Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? AppColors.primaryDark : Colors.transparent,
                border: Border.all(
                  color: filled ? AppColors.primaryDark : AppColors.fieldBorder,
                  width: 2,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _LoginErrorCard extends StatelessWidget {
  const _LoginErrorCard({
    required this.title,
    required this.message,
    this.boundDeviceId,
    required this.lockoutSeconds,
  });

  final String title;
  final String message;
  final String? boundDeviceId;
  final int lockoutSeconds;

  @override
  Widget build(BuildContext context) {
    return ArsitaCard(
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      borderColor: AppColors.destructiveStart,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.destructiveStart,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.bodyDark,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (lockoutSeconds > 0) ...[
            const SizedBox(height: 6),
            Text(
              'Coba lagi dalam $lockoutSeconds detik.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.destructiveStart,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
          if (boundDeviceId != null && boundDeviceId!.isNotEmpty) ...[
            const SizedBox(height: 6),
            SelectableText(
              'ID Perangkat: $boundDeviceId',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PinKeypad extends StatelessWidget {
  const _PinKeypad({
    required this.disabled,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
  });

  final bool disabled;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['⌫', '0', 'C'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: row.asMap().entries.map((entry) {
              final keyLabel = entry.value;
              final isLast = entry.key == row.length - 1;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: isLast ? 0 : 10),
                  child: _KeypadKey(
                    label: keyLabel,
                    disabled: disabled,
                    onPressed: () {
                      if (keyLabel == '⌫') {
                        onBackspace();
                      } else if (keyLabel == 'C') {
                        onClear();
                      } else {
                        onDigit(keyLabel);
                      }
                    },
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}

class _KeypadKey extends StatelessWidget {
  const _KeypadKey({
    required this.label,
    required this.disabled,
    required this.onPressed,
  });

  final String label;
  final bool disabled;
  final VoidCallback onPressed;

  String get _semanticLabel {
    if (label == '⌫') return 'Hapus satu digit';
    if (label == 'C') return 'Bersihkan PIN';
    return 'Angka $label';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: !disabled,
      label: _semanticLabel,
      child: Opacity(
        opacity: disabled ? 0.5 : 1.0,
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.loginKeyBorder),
          ),
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Center(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.loginKeyText,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
