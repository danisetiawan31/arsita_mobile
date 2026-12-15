import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/arsita_dialog.dart';
import '../core/widgets/empty_view.dart';

/// Temporary "Segera hadir" overlay dialog for navigation targets before their phase.
class PlaceholderOverlayScreen extends StatelessWidget {
  const PlaceholderOverlayScreen({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return ArsitaDialog(
      title: title,
      subtitle: subtitle,
      onClose: () => context.pop(),
      body: const EmptyView(
        icon: Icons.hourglass_empty_rounded,
        message: 'Segera hadir',
      ),
    );
  }
}
