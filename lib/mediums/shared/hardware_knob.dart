import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Authentic rotating photographic hardware potentiometer knob.
/// Supports both circular radial drag and intuitive vertical drag (great for
/// one-hand phone control & desktop mouse), wrapped in [RepaintBoundary] for
/// locked 60fps rotation without rebuilding the surrounding hardware plate.
class HardwareRotaryKnob extends StatefulWidget {
  const HardwareRotaryKnob({
    super.key,
    required this.assetPath,
    required this.value,
    required this.onChanged,
    this.onTap,
    this.size = 56,
    this.min = 0.0,
    this.max = 1.0,
    this.label,
    this.labelColor = const Color(0xFFD8D0C4),
    this.indicatorColor = const Color(0xFFFFA838),
    this.showIndicatorTick = true,
  });

  final String assetPath;
  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback? onTap;
  final double size;
  final double min;
  final double max;
  final String? label;
  final Color labelColor;
  final Color indicatorColor;
  final bool showIndicatorTick;

  @override
  State<HardwareRotaryKnob> createState() => _HardwareRotaryKnobState();
}

class _HardwareRotaryKnobState extends State<HardwareRotaryKnob> {
  double? _lastAngle;

  double get _normalized {
    final span = widget.max - widget.min;
    if (span <= 0) return 0.5;
    return ((widget.value - widget.min) / span).clamp(0.0, 1.0);
  }

  void _applyNormalizedDelta(double deltaNorm) {
    final span = widget.max - widget.min;
    final next = (widget.value + deltaNorm * span).clamp(
      widget.min,
      widget.max,
    );
    if ((next - widget.value).abs() > span * 0.004) {
      widget.onChanged(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Authentic 270-degree potentiometer sweep (-135° to +135°)
    final angle = -math.pi * 0.75 + _normalized * (math.pi * 1.5);
    final center = Offset(widget.size / 2, widget.size / 2);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onPanStart: (d) {
            final off = d.localPosition - center;
            _lastAngle = off.distance > widget.size * 0.14
                ? math.atan2(off.dy, off.dx)
                : null;
          },
          onPanUpdate: (d) {
            final off = d.localPosition - center;
            if (_lastAngle != null && off.distance > widget.size * 0.16) {
              final cur = math.atan2(off.dy, off.dx);
              var diff = cur - _lastAngle!;
              if (diff > math.pi) diff -= 2 * math.pi;
              if (diff < -math.pi) diff += 2 * math.pi;
              _lastAngle = cur;
              _applyNormalizedDelta(diff / (math.pi * 1.5));
            } else {
              // Smooth vertical drag fallback for effortless thumb control
              _applyNormalizedDelta(-d.delta.dy / 130.0);
            }
          },
          onPanEnd: (_) => _lastAngle = null,
          child: RepaintBoundary(
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: Transform.rotate(
                angle: angle,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      widget.assetPath,
                      fit: BoxFit.contain,
                      cacheWidth: 200,
                    ),
                    if (widget.showIndicatorTick)
                      Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          margin: EdgeInsets.only(top: widget.size * 0.12),
                          width: math.max(2.2, widget.size * 0.055),
                          height: widget.size * 0.20,
                          decoration: BoxDecoration(
                            color: widget.indicatorColor,
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: [
                              BoxShadow(
                                color: widget.indicatorColor.withValues(
                                  alpha: 0.75,
                                ),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 3),
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: widget.labelColor,
              shadows: const [Shadow(color: Colors.black87, blurRadius: 4)],
            ),
          ),
        ],
      ],
    );
  }
}
