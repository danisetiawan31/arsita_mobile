import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../themes/app_theme.dart';
import 'arsita_button.dart';

/// Shared themed confirmation dialog with Indonesian "Batal" dismiss button.
class ArsitaConfirmDialog extends StatelessWidget {
  const ArsitaConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.cancelLabel = 'Batal',
    this.icon = Icons.help_outline,
    this.destructive = false,
    this.cancelAboveConfirm = false,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final IconData icon;
  final bool destructive;
  final bool cancelAboveConfirm;

  /// Shows a themed confirmation dialog and returns `true` only when confirmed.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Batal',
    IconData icon = Icons.help_outline,
    bool destructive = false,
    bool cancelAboveConfirm = false,
  }) async {
    final ext =
        Theme.of(context).extension<ArsitaTheme>() ?? ArsitaTheme.standard;
    final result = await showDialog<bool>(
      context: context,
      barrierColor: ext.scrimColor,
      builder: (_) => ArsitaConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        icon: icon,
        destructive: destructive,
        cancelAboveConfirm: cancelAboveConfirm,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final ext =
        Theme.of(context).extension<ArsitaTheme>() ?? ArsitaTheme.standard;
    final accent = destructive ? AppColors.destructiveStart : AppColors.primary;

    final cancelBtn = ArsitaButton(
      label: cancelLabel,
      variant: ArsitaButtonVariant.dismissSoft,
      onPressed: () => Navigator.of(context).pop(false),
    );

    final confirmBtn = ArsitaButton(
      label: confirmLabel,
      variant: destructive
          ? ArsitaButtonVariant.destructive
          : ArsitaButtonVariant.primary,
      onPressed: () => Navigator.of(context).pop(true),
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, AppColors.surfaceCream],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: ext.dialogShadow,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: accent, width: 4),
                    ),
                    child: Icon(icon, size: 36, color: accent),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.bodyInk,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (cancelAboveConfirm) ...[
                    cancelBtn,
                    const SizedBox(height: 10),
                    confirmBtn,
                  ] else ...[
                    confirmBtn,
                    const SizedBox(height: 10),
                    cancelBtn,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
