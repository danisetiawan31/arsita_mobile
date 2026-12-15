import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../themes/app_theme.dart';

/// Shared themed card matching ARSITA rounded warm surfaces and shadows.
class ArsitaCard extends StatelessWidget {
  const ArsitaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.gradient,
    this.backgroundColor,
    this.borderColor,
    this.radius,
    this.shadows,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color? borderColor;
  final double? radius;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final ext =
        Theme.of(context).extension<ArsitaTheme>() ?? ArsitaTheme.standard;
    final effectiveRadius = radius ?? ext.cardRadius;
    final effectiveGradient = backgroundColor == null
        ? (gradient ?? ext.cardGradient)
        : null;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        gradient: effectiveGradient,
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(color: borderColor ?? AppColors.softBorder),
        boxShadow: shadows ?? ext.cardShadow,
      ),
      child: child,
    );
  }
}
