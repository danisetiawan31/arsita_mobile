import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../themes/app_theme.dart';

/// Visual variants for [ArsitaButton].
enum ArsitaButtonVariant { primary, dismiss, dismissSoft, destructive, success }

/// Shared themed button supporting gradient, flat, loading, and disabled states.
class ArsitaButton extends StatelessWidget {
  const ArsitaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ArsitaButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
    this.height = 48,
    this.flatColor,
    this.borderRadius,
  });

  final String label;
  final VoidCallback? onPressed;
  final ArsitaButtonVariant variant;
  final Widget? icon;
  final bool isLoading;
  final bool fullWidth;
  final double height;
  final Color? flatColor;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final ext =
        Theme.of(context).extension<ArsitaTheme>() ?? ArsitaTheme.standard;
    final radius = borderRadius ?? ext.buttonRadius;
    final isDisabled = onPressed == null || isLoading;

    Gradient? gradient;
    Color? backgroundColor = flatColor;
    Color foregroundColor = Colors.white;
    List<BoxShadow>? shadow;

    if (backgroundColor == null) {
      switch (variant) {
        case ArsitaButtonVariant.primary:
          gradient = ext.primaryGradient;
          shadow = ext.buttonShadow;
        case ArsitaButtonVariant.dismiss:
          backgroundColor = AppColors.primary;
        case ArsitaButtonVariant.dismissSoft:
          backgroundColor = AppColors.softFill;
          foregroundColor = AppColors.primaryDark;
        case ArsitaButtonVariant.destructive:
          gradient = ext.destructiveGradient;
        case ArsitaButtonVariant.success:
          gradient = ext.successGradient;
      }
    }

    if (isDisabled) {
      foregroundColor = variant == ArsitaButtonVariant.dismissSoft
          ? AppColors.mutedText
          : Colors.white;
    }

    Widget content = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          IconTheme(
            data: IconThemeData(color: foregroundColor, size: 18),
            child: icon!,
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foregroundColor,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );

    return Opacity(
      opacity: isDisabled ? 0.55 : 1.0,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isDisabled ? null : onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: Ink(
            height: height < 48 ? 48 : height,
            width: fullWidth ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: gradient == null
                  ? (backgroundColor ?? AppColors.disabledGrey)
                  : null,
              gradient: gradient,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: isDisabled ? null : shadow,
            ),
            child: Center(widthFactor: fullWidth ? null : 1.0, child: content),
          ),
        ),
      ),
    );
  }
}
