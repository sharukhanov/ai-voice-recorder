import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Палитра и компоненты, вдохновлённые напрямую Atoms и Craft Docs:
/// - тёплая бумажная база `#F5F4EF` и белоснежные супер-скруглённые листы (`30px`);
/// - редакционная антиква `EditorialSerif` (Georgia) для заголовков;
/// - акварельный пастельный градиент `CraftWatercolorBackdrop` на экране записи;
/// - контрастные чёрные пилюли `#1A1918` (как `+ Habits` в Atoms) и тёплый янтарный акцент `#F26B2C`.
abstract final class GlassPalette {
  static const serifFamily = 'EditorialSerif';

  // Тёплая бумажная палитра Atoms
  static const bg = Color(0xFFF5F4EF);
  static const bgElevated = Color(0xFFFFFFFF);
  static const surface = Color(0xD9FFFFFF);
  static const surfaceStrong = Color(0xF0FFFFFF);
  static const surfaceTint = Color(0xFFECEAE2);
  static const surfaceSubtle = Color(0xFFF3F1EA);
  static const border = Color(0x141A1918);
  static const borderSoft = Color(0x0E1A1918);

  // Контрастная тёплая типографика
  static const textPrimary = Color(0xFF1A1918);
  static const textSecondary = Color(0xFF6B6860);
  static const textMuted = Color(0xFF9C988F);

  // Акценты (Atoms warm orange + Craft sapphire)
  static const warmOrange = Color(0xFFF26B2C);
  static const indigo = Color(0xFF2F6BFF);
  static const violet = Color(0xFF7B61FF);
  static const amber = Color(0xFFE07A2F);
  static const coral = Color(0xFFE54865);
  static const teal = Color(0xFF0E9F8E);
  static const emerald = Color(0xFF18A957);

  static const inkButton = Color(0xFF1A1918);

  static const speakerColors = [
    Color(0xFF2F6BFF),
    Color(0xFFF26B2C),
    Color(0xFF0E9F8E),
    Color(0xFF7B61FF),
    Color(0xFFE54865),
  ];

  static Color speakerColor(int speaker) => speakerColors[(speaker - 1).abs() % speakerColors.length];

  static TextStyle serif({
    double size = 24,
    FontWeight weight = FontWeight.w400,
    double height = 1.2,
    double letterSpacing = -0.4,
    Color color = textPrimary,
  }) =>
      TextStyle(
        fontFamily: serifFamily,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );
}

ThemeData buildGlassTheme() {
  final base = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: const ColorScheme.light(
      primary: GlassPalette.inkButton,
      secondary: GlassPalette.warmOrange,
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFCFFFFFF),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: GlassPalette.surfaceSubtle,
      hintStyle: const TextStyle(color: GlassPalette.textMuted, fontSize: 14),
      labelStyle: const TextStyle(color: GlassPalette.textSecondary, fontSize: 13.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: GlassPalette.inkButton, width: 1.4),
      ),
    ),
  );
}

/// Тёплый бумажный фон Atoms (`#F5F4EF`) или выразительный пастельный акварельный градиент Craft
/// (персик + прохладная мята + лаванда, как на 4-м экране Craft Docs).
class AmbientBackdrop extends StatelessWidget {
  const AmbientBackdrop({super.key, required this.child, this.topTint = false});
  final Widget child;
  final bool topTint;

  @override
  Widget build(BuildContext context) {
    if (!topTint) {
      return Container(color: GlassPalette.bg, child: child);
    }
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.42, 0.78, 1.0],
          colors: [
            Color(0xFFEFD7C8), // тёплый персик Craft
            Color(0xFFD5E3E8), // прохладный мятно-голубой туман
            Color(0xFFE4DCF0), // мягкая лаванда
            Color(0xFFF3EFE8), // тёплая бумага внизу
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Супер-скруглённая бумажная карточка (Atoms / Craft): чистый белый лист с мягкой тёплой тенью.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 28,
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
          splashColor: const Color(0x0A1A1918),
          highlightColor: const Color(0x061A1918),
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
            color: Color(0x0C1A1918),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x061A1918),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: borderRadius, child: inner),
    );
  }
}

/// Парящая матовая белая пилюля (Craft / Atoms).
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
          color: color ?? GlassPalette.surfaceStrong,
          border: Border.all(color: borderColor ?? Colors.white.withValues(alpha: 0.85), width: 1),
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
                BoxShadow(color: Color(0x121A1918), blurRadius: 16, offset: Offset(0, 5)),
                BoxShadow(color: Color(0x061A1918), blurRadius: 3, offset: Offset(0, 1)),
              ],
            )
          : null,
      child: ClipRRect(borderRadius: radius, child: content),
    );
  }
}

/// Круглая парящая кнопка-иконка (как `<` и `×` в Craft и Atoms).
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
      color: Colors.white.withValues(alpha: 0.86),
      borderColor: Colors.white,
      child: Icon(icon, size: 19, color: GlassPalette.textPrimary),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Плавное появление элементов при входе на экран.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 12,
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
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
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

/// Минималистичный цветной бейдж спикера.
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
              color: c.withValues(alpha: 0.12),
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
