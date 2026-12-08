import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Палитра и стеклянные компоненты в стиле Liquid Glass (Smart Ring / Hydroflask / iOS 26).
abstract final class GlassPalette {
  static const bg = Color(0xFF0A0B0F);
  static const bgElevated = Color(0xFF13151D);
  static const surface = Color(0x14FFFFFF); // 8% white
  static const surfaceStrong = Color(0x22FFFFFF); // 13% white
  static const border = Color(0x26FFFFFF); // 15% white hairline
  static const borderSoft = Color(0x14FFFFFF);

  static const textPrimary = Color(0xFFF5F6FA);
  static const textSecondary = Color(0xFF9EA3B5);
  static const textMuted = Color(0xFF6B7082);

  static const indigo = Color(0xFF5B6BFF);
  static const violet = Color(0xFF8B5CF6);
  static const amber = Color(0xFFE8864A);
  static const coral = Color(0xFFFF5E7E);
  static const teal = Color(0xFF2DD4BF);
  static const emerald = Color(0xFF34D399);

  static const speakerColors = [
    Color(0xFF8B7BFF), // Спикер 1 — фиолетовый
    Color(0xFFFF6B8B), // Спикер 2 — коралловый
    Color(0xFF2DD4BF), // Спикер 3 — бирюзовый
    Color(0xFFF59E0B), // Спикер 4 — янтарный
    Color(0xFF38BDF8), // Спикер 5 — голубой
  ];

  static Color speakerColor(int speaker) => speakerColors[(speaker - 1).abs() % speakerColors.length];
}

ThemeData buildGlassTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: const ColorScheme.dark(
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
      backgroundColor: const Color(0xFF1D2030),
      contentTextStyle: const TextStyle(color: GlassPalette.textPrimary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFF161823),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: GlassPalette.border),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFF141621),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0x12FFFFFF),
      hintStyle: const TextStyle(color: GlassPalette.textMuted),
      labelStyle: const TextStyle(color: GlassPalette.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: GlassPalette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: GlassPalette.borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: GlassPalette.indigo, width: 1.4),
      ),
    ),
  );
}

/// Тёмный атмосферный фон с мягкими световыми пятнами (индиго + янтарь).
class AmbientBackdrop extends StatelessWidget {
  const AmbientBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: GlassPalette.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -120,
            left: -80,
            child: _GlowOrb(size: 340, color: GlassPalette.indigo.withValues(alpha: 0.22)),
          ),
          Positioned(
            top: 140,
            right: -110,
            child: _GlowOrb(size: 320, color: GlassPalette.amber.withValues(alpha: 0.16)),
          ),
          Positioned(
            bottom: -140,
            left: 40,
            child: _GlowOrb(size: 300, color: GlassPalette.violet.withValues(alpha: 0.14)),
          ),
          child,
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

/// Карточка из матового стекла с размытием и тонким световым бликом по краю.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.gradient,
    this.color,
    this.blur = 20,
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
    Widget inner = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          color: gradient == null ? (color ?? GlassPalette.surface) : null,
          gradient: gradient,
          border: Border.all(color: GlassPalette.border, width: 1),
        ),
        child: child,
      ),
    );

    if (onTap != null) {
      inner = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: borderRadius,
          splashColor: const Color(0x18FFFFFF),
          highlightColor: const Color(0x0FFFFFFF),
          onTap: onTap,
          child: inner,
        ),
      );
    }

    return ClipRRect(borderRadius: borderRadius, child: inner);
  }
}

/// Компактная стеклянная пилюля (статус, кнопка Play, фильтр).
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.color,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    Widget content = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: color ?? GlassPalette.surfaceStrong,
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
    return ClipRRect(borderRadius: radius, child: content);
  }
}

/// Круглая стеклянная кнопка-иконка (назад, поиск, поделиться).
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
      child: Icon(icon, size: 20, color: GlassPalette.textPrimary),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Визуальная аудиоволна для hero-карточки и плеера.
class WaveformView extends StatelessWidget {
  const WaveformView({
    super.key,
    required this.seed,
    this.bars = 34,
    this.height = 38,
    this.progress = 0.35,
  });

  final int seed;
  final int bars;
  final double height;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final rng = math.Random(seed);
    final heights = List<double>.generate(bars, (i) {
      // Плавная огибающая, как в Smart Ring: выше к центру, ниже по краям.
      final center = 1 - ((i / (bars - 1)) - 0.5).abs() * 1.4;
      final base = (0.25 + rng.nextDouble() * 0.75) * center.clamp(0.25, 1.0);
      return (base * height).clamp(5.0, height);
    });
    final activeBars = (bars * progress).round();
    return SizedBox(
      height: height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < bars; i++)
            Container(
              width: 3,
              height: heights[i],
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: i < activeBars
                    ? GlassPalette.textPrimary.withValues(alpha: 0.92)
                    : GlassPalette.textPrimary.withValues(alpha: 0.28),
              ),
            ),
        ],
      ),
    );
  }
}

/// Цветной бейдж спикера, как в AIREC, но в стеклянном стиле.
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
              color: c.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: c.withValues(alpha: 0.65)),
            ),
            child: Text(
              '$speaker',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            name,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c),
          ),
        ],
      ),
    );
  }
}
