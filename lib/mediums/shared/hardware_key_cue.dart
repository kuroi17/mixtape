import 'package:flutter/material.dart';

/// Subtle backlit silkscreen/LED tap zone placed directly over a real
/// photographed hardware button so interactive controls immediately stand out
/// without adding external Flutter boxes or redundant remote panels.
class HardwareKeyCue extends StatelessWidget {
  const HardwareKeyCue({
    super.key,
    required this.onTap,
    this.onLongPress,
    this.icon,
    this.label,
    this.accent = const Color(0xFFFFA838),
    this.active = false,
    this.borderRadius = 5,
    this.iconSize = 14,
  });

  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final IconData? icon;
  final String? label;
  final Color accent;
  final bool active;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return Material(
      color: active
          ? accent.withValues(alpha: 0.30)
          : Colors.black.withValues(alpha: 0.36),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: radius,
        splashColor: accent.withValues(alpha: 0.45),
        highlightColor: accent.withValues(alpha: 0.22),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: active
                  ? accent.withValues(alpha: 0.95)
                  : accent.withValues(alpha: 0.55),
              width: active ? 1.4 : 1.0,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.45),
                      blurRadius: 7,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null)
                  Icon(
                    icon,
                    size: iconSize,
                    color: active ? Colors.white : accent,
                  ),
                if (icon != null && label != null) const SizedBox(width: 2),
                if (label != null)
                  Text(
                    label!,
                    style: TextStyle(
                      color: active ? Colors.white : accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                      fontFamily: 'monospace',
                      shadows: const [
                        Shadow(color: Colors.black, blurRadius: 3),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
