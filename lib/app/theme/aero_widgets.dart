import 'package:flutter/material.dart';
import 'package:mixtape/app/theme/aero_theme.dart';

/// Authentic pre-baked Pinterest vintage cassette wall backdrop with baked
/// nocturnal vignette (zero live BackdropFilter blur for locked 60fps).
class AeroMeshBackground extends StatelessWidget {
  const AeroMeshBackground({
    super.key,
    required this.child,
    this.welcomeVariant = false,
  });

  final Widget child;
  final bool welcomeVariant;

  @override
  Widget build(BuildContext context) {
    final asset = welcomeVariant
        ? 'assets/textures/welcome_cassette_wall.jpg'
        : 'assets/textures/cassette_wall_bg.jpg';

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AeroColors.canvasDark),
        Positioned.fill(
          child: IgnorePointer(
            child: Image.asset(
              asset,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.low,
              gaplessPlayback: true,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Matte nocturnal anodized hardware plate with crisp 1px edge definition
/// and warm amber highlight rim when selected.
class AeroSurface extends StatelessWidget {
  const AeroSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 18,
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
                  Color(0xF2272A32),
                  Color(0xF21D2027),
                  Color(0xF215171C),
                ]
              : const [
                  AeroColors.plateTop,
                  AeroColors.plateMid,
                  AeroColors.plateBottom,
                ],
        ),
        border: Border.all(
          color: highlight ? AeroColors.aquaDeep : AeroColors.borderOuter,
          width: highlight ? 1.35 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: highlight ? 0.50 : 0.38),
            blurRadius: highlight ? 18 : 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}

/// Recessed dark hardware bezel well for search bars, LCD readouts, and tabs.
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
          color: darkLcd ? const Color(0xFF2B323D) : AeroColors.borderSoft,
        ),
      ),
      child: child,
    );
  }
}

/// Tactile VU-amber / Braun hardware action pill button with physical press
/// depression and clean warm contrast.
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
    final hPad = widget.compact ? 14.0 : 22.0;
    final vPad = widget.compact ? 8.5 : 13.0;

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
        duration: const Duration(milliseconds: 85),
        transform: Matrix4.translationValues(0, _pressed ? 1.4 : 0.0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: !enabled
                ? const [Color(0xFF3E414A), Color(0xFF2E3138)]
                : _pressed
                ? const [Color(0xFFD16914), Color(0xFFB55109)]
                : const [
                    AeroColors.aquaTop,
                    AeroColors.aquaMid,
                    AeroColors.aquaBounce,
                  ],
          ),
          border: Border.all(
            color: enabled ? const Color(0xFFFFC97D) : AeroColors.borderOuter,
            width: 1.0,
          ),
          boxShadow: [
            if (enabled && !_pressed)
              BoxShadow(
                color: AeroColors.aquaBounce.withValues(alpha: 0.42),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(
                widget.icon,
                size: widget.compact ? 16 : 18,
                color: enabled ? const Color(0xFF1A1006) : AeroColors.inkMuted,
              ),
              const SizedBox(width: 7),
            ],
            Text(
              widget.label,
              style: TextStyle(
                color: enabled ? const Color(0xFF1A1006) : AeroColors.inkMuted,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
                fontSize: widget.compact ? 13 : 14.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Matte anodized charcoal hardware pill button for secondary shell actions.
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
    final vPad = widget.compact ? 7.5 : 10.5;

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
        duration: const Duration(milliseconds: 85),
        transform: Matrix4.translationValues(0, _pressed ? 1.0 : 0.0, 0),
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.selected || _pressed
                ? const [Color(0xFF2D313B), Color(0xFF20232B)]
                : const [Color(0xFF272A32), Color(0xFF1A1C22)],
          ),
          border: Border.all(
            color: widget.selected ? AeroColors.aquaDeep : AeroColors.borderOuter,
            width: widget.selected ? 1.2 : 1.0,
          ),
          boxShadow: [
            if (!_pressed)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: 6,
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
                fontWeight: FontWeight.w700,
                fontSize: widget.compact ? 12.5 : 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular matte anodized hardware icon key.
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
        duration: const Duration(milliseconds: 85),
        width: widget.size,
        height: widget.size,
        transform: Matrix4.translationValues(0, _pressed ? 1.0 : 0.0, 0),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.active
                ? const [AeroColors.aquaTop, AeroColors.aquaBounce]
                : _pressed
                ? const [Color(0xFF17191F), Color(0xFF23262E)]
                : const [Color(0xFF2B2E38), Color(0xFF1B1D23)],
          ),
          border: Border.all(
            color: widget.active ? const Color(0xFFFFC97D) : AeroColors.borderOuter,
          ),
          boxShadow: [
            if (!_pressed)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.36),
                blurRadius: 6,
                offset: const Offset(0, 2.5),
              ),
          ],
        ),
        child: Icon(
          widget.icon,
          size: widget.size * 0.48,
          color: widget.active
              ? const Color(0xFF1A1006)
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

/// Minimal frameless floating circular trigger used on Carousel & Stage corners
/// (no heavy SaaS bar box or glossy borders).
class FloatingIconTrigger extends StatefulWidget {
  const FloatingIconTrigger({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.ledColor,
    this.size = 36,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? ledColor;
  final double size;

  @override
  State<FloatingIconTrigger> createState() => _FloatingIconTriggerState();
}

class _FloatingIconTriggerState extends State<FloatingIconTrigger> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final btn = GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 80),
        scale: _pressed ? 0.90 : 1.0,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.42),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                widget.icon,
                size: widget.size * 0.50,
                color: AeroColors.inkPrimary.withValues(alpha: 0.92),
              ),
              if (widget.ledColor != null)
                Positioned(
                  right: 5,
                  top: 5,
                  child: AeroLedDot(color: widget.ledColor!, size: 6.5),
                ),
            ],
          ),
        ),
      ),
    );
    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: btn);
    }
    return btn;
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
          color: Colors.black.withValues(alpha: 0.35),
          width: 0.7,
        ),
        boxShadow: [
          if (isLit)
            BoxShadow(
              color: color.withValues(alpha: 0.7),
              blurRadius: 6,
              spreadRadius: 0.8,
            ),
        ],
      ),
    );
  }
}
