import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Светлая воздушная палитра в стиле современного iOS Liquid Glass + Dribbble editorial minimalism.
abstract final class GlassPalette {
  // Воздушный студийный светлый фон
  static const bg = Color(0xFFF6F7FA);
  static const bgElevated = Color(0xFFFFFFFF);
  static const surface = Color(0xD9FFFFFF); // 85% чистое белое стекло
  static const surfaceStrong = Color(0xF2FFFFFF); // 95% белое стекло
  static const surfaceTint = Color(0xFFEEF1F6); // мягкий серый для инпутов/вторичных пилюль
  static const border = Color(0xFFE6E9F0); // тончайшая воздушная граница
  static const borderSoft = Color(0xFFF0F2F7);
  static const glassBorder = Color(0xB3FFFFFF); // светлый блик стекла

  // Контрастная типографика
  static const textPrimary = Color(0xFF111214);
  static const textSecondary = Color(0xFF646B7A);
  static const textMuted = Color(0xFF939AA8);

  // Чистые акценты
  static const indigo = Color(0xFF2F6BFF); // королевский синий (главный акцент)
  static const violet = Color(0xFF7C5CFF);
  static const amber = Color(0xFFF08A38);
  static const coral = Color(0xFFE84C68);
  static const teal = Color(0xFF0EA597);
  static const emerald = Color(0xFF16B364);

  static const inkButton = Color(0xFF111214); // лаконичные чёрные кнопки-пилюли

  static const speakerColors = [
    Color(0xFF2F6BFF), // Спикер 1 — синий
    Color(0xFFE84C68), // Спикер 2 — коралловый
    Color(0xFF0EA597), // Спикер 3 — бирюзовый
    Color(0xFFD97706), // Спикер 4 — янтарный
    Color(0xFF7C5CFF), // Спикер 5 — фиолетовый
  ];

  static Color speakerColor(int speaker) => speakerColors[(speaker - 1).abs() % speakerColors.length];
}

ThemeData buildGlassTheme() {
  final base = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: const ColorScheme.light(
      primary: GlassPalette.indigo,
      secondary: GlassPalette.amber,
      surface: GlassPalette.bgElevated,
      onSurface: GlassPalette.textPrimary,
      onSurfaceVariant: GlassPalette.textSecondary,
      error: GlassPalette.coral,
    ),
    useMaterial3: true,
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: GlassPalette.textPrimary,
    ),
    dividerTheme: const DividerThemeData(color: GlassPalette.borderSoft, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: GlassPalette.inkButton,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: GlassPalette.border),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFAFFFFFF),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: GlassPalette.surfaceTint,
      hintStyle: const TextStyle(color: GlassPalette.textMuted),
      labelStyle: const TextStyle(color: GlassPalette.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: GlassPalette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: GlassPalette.indigo, width: 1.5),
      ),
    ),
  );
}

/// Лёгкий воздушный фон `#F6F7FA` с едва заметными дышащими пастельными бликами.
class AmbientBackdrop extends StatefulWidget {
  const AmbientBackdrop({super.key, required this.child, this.animate = false});
  final Widget child;
  final bool animate;

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 9));
    if (widget.animate) _ctrl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant AmbientBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.animate && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: GlassPalette.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (_, _) {
              final t = widget.animate ? Curves.easeInOutSine.transform(_ctrl.value) : 0.3;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: -110 + (t * 28),
                    left: -70 + (t * 24),
                    child: _GlowOrb(size: 320, color: GlassPalette.indigo.withValues(alpha: 0.08)),
                  ),
                  Positioned(
                    top: 120 - (t * 24),
                    right: -100 + (t * 16),
                    child: _GlowOrb(size: 300, color: GlassPalette.amber.withValues(alpha: 0.07)),
                  ),
                  Positioned(
                    bottom: -130 + (t * 20),
                    left: 50 - (t * 22),
                    child: _GlowOrb(size: 280, color: GlassPalette.violet.withValues(alpha: 0.06)),
                  ),
                ],
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, Colors.transparent]),
        ),
      ),
    );
  }
}

/// Воздушная белая карточка с лёгкой тенью и едва заметным стеклянным бликом (без тяжёлых рамок).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.gradient,
    this.color,
    this.blur = 0,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient? gradient;
  final Color? color;
  final double blur;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    Widget inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: gradient == null ? (color ?? GlassPalette.bgElevated) : null,
        gradient: gradient,
        border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 1),
      ),
      child: child,
    );

    if (blur > 0) {
      inner = BackdropFilter(filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: inner);
    }

    if (onTap != null) {
      inner = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: borderRadius,
          splashColor: GlassPalette.indigo.withValues(alpha: 0.06),
          highlightColor: GlassPalette.indigo.withValues(alpha: 0.03),
          onTap: onTap,
          child: inner,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A111827),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x06111827),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: borderRadius, child: inner),
    );
  }
}

/// Светлая стеклянная пилюля в стиле iOS 26 Liquid Glass.
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.color,
    this.borderColor,
    this.elevated = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    Widget content = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: color ?? GlassPalette.surface,
          border: Border.all(color: borderColor ?? GlassPalette.border),
        ),
        child: child,
      ),
    );
    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(borderRadius: radius, onTap: onTap, child: content),
      );
    }
    return Container(
      decoration: elevated
          ? BoxDecoration(
              borderRadius: radius,
              boxShadow: const [
                BoxShadow(color: Color(0x0D111827), blurRadius: 18, offset: Offset(0, 6)),
              ],
            )
          : null,
      child: ClipRRect(borderRadius: radius, child: content),
    );
  }
}

/// Круглая светлая стеклянная кнопка-иконка (назад, поиск, поделиться).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.onTap, this.tooltip});

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = GlassPill(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      color: GlassPalette.surfaceStrong,
      child: Icon(icon, size: 20, color: GlassPalette.textPrimary),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Живая дышащая аудиоволна (может быть статичной или плавно анимированной).
class WaveformView extends StatefulWidget {
  const WaveformView({
    super.key,
    required this.seed,
    this.bars = 30,
    this.height = 30,
    this.progress = 0.45,
    this.animate = false,
  });

  final int seed;
  final int bars;
  final double height;
  final double progress;
  final bool animate;

  @override
  State<WaveformView> createState() => _WaveformViewState();
}

class _WaveformViewState extends State<WaveformView> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<double> _base;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(widget.seed);
    _base = List<double>.generate(widget.bars, (i) {
      final center = 1 - ((i / (widget.bars - 1)) - 0.5).abs() * 1.35;
      return (0.25 + rng.nextDouble() * 0.75) * center.clamp(0.25, 1.0);
    });
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
    if (widget.animate) _ctrl.repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeBars = (widget.bars * widget.progress).round();
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final phase = _ctrl.value * math.pi * 2;
        return SizedBox(
          height: widget.height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.bars; i++)
                Container(
                  width: 3,
                  height: ((_base[i] *
                              (widget.animate ? (0.72 + 0.28 * math.sin(phase + i * 0.45)) : 1.0)) *
                          widget.height)
                      .clamp(5.0, widget.height),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: i < activeBars
                        ? GlassPalette.indigo.withValues(alpha: 0.85)
                        : GlassPalette.textMuted.withValues(alpha: 0.35),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Плавное каскадное появление элемента при входе на экран.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 18,
  });

  final Widget child;
  final Duration delay;
  final double offsetY;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _curve;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
    _curve = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    if (widget.delay == Duration.zero) {
      _ctrl.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (!_disposed && mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (_, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, widget.offsetY * (1 - _curve.value)),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Цветной бейдж спикера в чистом светлом стиле.
class SpeakerBadge extends StatelessWidget {
  const SpeakerBadge({super.key, required this.speaker, required this.name, this.onTap});

  final int speaker;
  final String name;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = GlassPalette.speakerColor(speaker);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              '$speaker',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            name,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c),
          ),
        ],
      ),
    );
  }
}
