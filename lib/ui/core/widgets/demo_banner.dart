import 'package:flutter/material.dart';

/// Displays a visible DEMO banner above [child] when fake repositories are active.
class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key, required this.isDemo, required this.child});

  final bool isDemo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isDemo) {
      return child;
    }

    return Column(
      children: [
        Material(
          color: const Color(0xFFFFB300),
          child: SafeArea(
            bottom: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'DEMO',
                    style: TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 1.0,
                    ),
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Data simulasi aktif',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.black87, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
