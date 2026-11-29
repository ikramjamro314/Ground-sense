import 'package:flutter/material.dart';

/// Reusable status dot with optional glow effect and border.
class StatusDot extends StatelessWidget {
  final Color color;
  final double size;
  final bool hasGlow;
  final Border? border;

  const StatusDot({
    super.key,
    required this.color,
    this.size = 8.0,
    this.hasGlow = false,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: border,
        boxShadow: hasGlow
            ? [
                BoxShadow(
                  color: color.withAlpha(100),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }
}
