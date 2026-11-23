import 'package:flutter/material.dart';
import 'package:mixtape/app/theme/aero_theme.dart';

/// Brushed metallic silver canvas with subtle micro-dot weave texture and
/// ambient vignette matching early-2000s Y2K / Frutiger Aero desktop shells.
class AeroMeshBackground extends StatelessWidget {
  const AeroMeshBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.0, -0.35),
              radius: 1.25,
              colors: [
                AeroColors.canvasLight,
                AeroColors.canvasMid,
                AeroColors.canvasDark,
              ],
              stops: [0.0, 0.58, 1.0],
            ),
          ),
        ),
        const IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(painter: _MicroMeshPainter()),
          ),
        ),
        child,
      ],
    );
  }
}

class _MicroMeshPainter extends CustomPainter {
  const _MicroMeshPainter();

  static final Paint _lightDot = Paint()
    ..color = Colors.white.withValues(alpha: 0.22)
    ..strokeWidth = 1.0;

  static final Paint _darkDot = Paint()
    ..color = const Color(0xFF5A636E).withValues(alpha: 0.11)
    ..strokeWidth = 1.0;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 7.0;
    for (double y = 0; y < size.height; y += step) {
      final offset = ((y / step).floor().isEven) ? 0.0 : step * 0.5;
      for (double x = offset; x < size.width; x += step) {
        canvas.drawRect(Rect.fromLTWH(x, y, 1.2, 1.2), _darkDot);
        canvas.drawRect(Rect.fromLTWH(x + 1.0, y + 1.0, 1.0, 1.0), _lightDot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MicroMeshPainter oldDelegate) => false;
}

/// Frosted brushed-silver metallic plate with crisp outer rim, top specular
/// highlight, and soft ambient shadow.
class AeroSurface extends StatelessWidget {
  const AeroSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.highlight = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: highlight
              ? const [
                  Color(0xFFF3F6F9),
                  Color(0xFFE1E6EC),
                  Color(0xFFCED5DE),
                ]
              : const [
                  AeroColors.plateTop,
                  AeroColors.plateMid,
                  AeroColors.plateBottom,
                ],
        ),
        border: Border.all(
          color: highlight ? AeroColors.aquaMid : AeroColors.borderOuter,
          width: highlight ? 1.3 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F2733).withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
          const BoxShadow(
            color: Color(0x88FFFFFF),
            blurRadius: 0,
            offset: Offset(0, -1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: Stack(
          children: [
            // Subtle upper bevel gloss edge
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 1.5,
              child: ColoredBox(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Recessed metallic well for search boxes, LCD strips, and segmented toggles.
class InsetWell extends StatelessWidget {
  const InsetWell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.borderRadius = 14,
    this.darkLcd = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool darkLcd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: darkLcd
              ? const [AeroColors.lcdBgTop, AeroColors.lcdBgBottom]
              : const [AeroColors.wellTop, AeroColors.wellBottom],
        ),
        border: Border.all(
          color: darkLcd ? const Color(0xFF3E4A58) : AeroColors.borderOuter,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: darkLcd ? 0.28 : 0.65),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Iconic glossy Aqua / Frutiger Aero cobalt-blue pill button with specular
/// glass highlight capsule and tactile physical press depression.
class GlossyPillButton extends StatefulWidget {
  const GlossyPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool compact;

  @override
  State<GlossyPillButton> createState() => _GlossyPillButtonState();
}

class _GlossyPillButtonState extends State<GlossyPillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final hPad = widget.compact ? 14.0 : 20.0;
    final vPad = widget.compact ? 8.0 : 12.0;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _pressed ? 1.2 : 0.0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: !enabled
                ? const [Color(0xFFAAB4C0), Color(0xFF8C97A4)]
                : _pressed
                ? const [
                    Color(0xFF1462C4),
                    Color(0xFF0C4BA3),
                    Color(0xFF1C75DB),
                  ]
                : const [
                    AeroColors.aquaTop,
                    AeroColors.aquaMid,
                    AeroColors.aquaDeep,
                    AeroColors.aquaBounce,
                  ],
            stops: !enabled
                ? const [0.0, 1.0]
                : _pressed
                ? const [0.0, 0.55, 1.0]
                : const [0.0, 0.46, 0.54, 1.0],
          ),
          border: Border.all(
            color: enabled ? AeroColors.aquaRim : AeroColors.borderOuter,
            width: 1.0,
          ),
          boxShadow: [
            if (enabled && !_pressed)
              BoxShadow(
                color: AeroColors.aquaDeep.withValues(alpha: 0.34),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Upper Aqua glass reflection highlight
              Positioned(
                top: 1.5,
                left: 6,
                right: 6,
                height: widget.compact ? 12 : 16,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: enabled ? 0.62 : 0.25),
                        Colors.white.withValues(alpha: 0.06),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        size: widget.compact ? 16 : 18,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 7),
                    ],
                    Text(
                      widget.label,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: widget.compact ? 13 : 14.5,
                        shadows: const [
                          Shadow(
                            color: Color(0x6600245C),
                            offset: Offset(0, 1),
                            blurRadius: 1.5,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Brushed chrome pill button for secondary shell actions.
class ChromePillButton extends StatefulWidget {
  const ChromePillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.selected = false,
    this.compact = false,
    this.ledColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool selected;
  final bool compact;
  final Color? ledColor;

  @override
  State<ChromePillButton> createState() => _ChromePillButtonState();
}

class _ChromePillButtonState extends State<ChromePillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final hPad = widget.compact ? 12.0 : 16.0;
    final vPad = widget.compact ? 7.0 : 10.0;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _pressed ? 1.0 : 0.0, 0),
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.selected || _pressed
                ? const [Color(0xFFC5CCD4), Color(0xFFDCE1E7)]
                : const [
                    Color(0xFFF6F8FA),
                    Color(0xFFDBE0E6),
                    Color(0xFFCED4DC),
                  ],
          ),
          border: Border.all(
            color: widget.selected ? AeroColors.aquaMid : AeroColors.borderOuter,
            width: widget.selected ? 1.25 : 1.0,
          ),
          boxShadow: [
            if (!_pressed)
              BoxShadow(
                color: const Color(0xFF1F2733).withValues(alpha: 0.14),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.ledColor != null) ...[
              AeroLedDot(color: widget.ledColor!, size: 7),
              const SizedBox(width: 6),
            ],
            if (widget.icon != null) ...[
              Icon(
                widget.icon,
                size: widget.compact ? 15 : 17,
                color: enabled ? AeroColors.inkPrimary : AeroColors.inkMuted,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              widget.label,
              style: TextStyle(
                color: enabled ? AeroColors.inkPrimary : AeroColors.inkMuted,
                fontWeight: FontWeight.w600,
                fontSize: widget.compact ? 12.5 : 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular brushed-chrome hardware orb button (echoing the Resonance top dock).
class ChromeIconButton extends StatefulWidget {
  const ChromeIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 42,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final bool active;

  @override
  State<ChromeIconButton> createState() => _ChromeIconButtonState();
}

class _ChromeIconButtonState extends State<ChromeIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final button = GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        width: widget.size,
        height: widget.size,
        transform: Matrix4.translationValues(0, _pressed ? 1.0 : 0.0, 0),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.active
                ? const [AeroColors.aquaTop, AeroColors.aquaDeep]
                : _pressed
                ? const [Color(0xFFC3CAD3), Color(0xFFDCE1E7)]
                : const [
                    Color(0xFFF8FAFC),
                    Color(0xFFDDE2E8),
                    Color(0xFFC7CFD8),
                  ],
          ),
          border: Border.all(
            color: widget.active ? AeroColors.aquaRim : AeroColors.borderOuter,
          ),
          boxShadow: [
            if (!_pressed)
              BoxShadow(
                color: const Color(0xFF1F2733).withValues(alpha: 0.18),
                blurRadius: 6,
                offset: const Offset(0, 2.5),
              ),
          ],
        ),
        child: Icon(
          widget.icon,
          size: widget.size * 0.48,
          color: widget.active
              ? Colors.white
              : enabled
              ? AeroColors.inkPrimary
              : AeroColors.inkMuted,
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

/// Tiny physical hardware LED indicator dot with subtle bloom.
class AeroLedDot extends StatelessWidget {
  const AeroLedDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isLit = color != AeroColors.ledOff;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.25),
          width: 0.7,
        ),
        boxShadow: [
          if (isLit)
            BoxShadow(
              color: color.withValues(alpha: 0.65),
              blurRadius: 6,
              spreadRadius: 0.8,
            ),
        ],
      ),
    );
  }
}
