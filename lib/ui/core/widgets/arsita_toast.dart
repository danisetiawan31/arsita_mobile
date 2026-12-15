import 'dart:async';

import 'package:flutter/material.dart';

import '../themes/app_colors.dart';

enum ArsitaToastKind { success, error, info }

/// Styled top toast matching ARSITA notification styling.
class ArsitaToast extends StatelessWidget {
  const ArsitaToast({
    super.key,
    required this.message,
    this.kind = ArsitaToastKind.info,
  });

  final String message;
  final ArsitaToastKind kind;

  @override
  Widget build(BuildContext context) {
    final (bg, icon) = switch (kind) {
      ArsitaToastKind.success => (
        AppColors.toastSuccess,
        Icons.check_circle_outline,
      ),
      ArsitaToastKind.error => (AppColors.toastError, Icons.error_outline),
      ArsitaToastKind.info => (AppColors.infoBlue, Icons.info_outline),
    };

    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Displays a transient [ArsitaToast] near the top of the nearest [Overlay].
void showArsitaToast(
  BuildContext context, {
  required String message,
  ArsitaToastKind kind = ArsitaToastKind.info,
  Duration duration = const Duration(milliseconds: 2500),
}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => Positioned(
      top: MediaQuery.paddingOf(ctx).top + 16,
      left: 16,
      right: 16,
      child: IgnorePointer(
        child: Center(
          child: ArsitaToast(message: message, kind: kind),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Timer(duration, () {
    if (entry.mounted) {
      entry.remove();
    }
  });
}
