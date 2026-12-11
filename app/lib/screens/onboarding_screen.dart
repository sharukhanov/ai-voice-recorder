import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme.dart';
import 'home_shell.dart';

/// Строгий, воздушный онбординг: чистый 3D-объект по центру,
/// плавное появление при входе и сдержанный параллакс при свайпе.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});

  /// Если открыто повторно из Настроек — по завершении просто закрываем экран.
  final bool replay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  double _pageOffset = 0;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _pageCtrl.addListener(() {
      if (_pageCtrl.hasClients && _pageCtrl.page != null) {
        setState(() => _pageOffset = _pageCtrl.page!);
      }
    });
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _finish({int initialTab = 0}) {
    final store = StoreScope.of(context);
    store.settings.onboardingSeen = true;
    if (widget.replay) {
      Navigator.pop(context, initialTab);
      return;
    }
    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, _, _) => HomeShell(initialTab: initialTab),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    );
  }

  void _next() {
    if (_page < 2) {
      _pageCtrl.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stepNum = '0${_page + 1}';

    return AmbientBackdrop(
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // Верхняя строка: номер шага 01/03 и «Пропустить»
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 18, 4),
                child: Row(
                  children: [
                    GlassPill(
                      elevated: false,
                      color: GlassPalette.surfaceStrong,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          '$stepNum / 03',
                          key: ValueKey(stepNum),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                            color: GlassPalette.textPrimary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: _page < 2 ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: IgnorePointer(
                        ignoring: _page >= 2,
                        child: TextButton(
                          onPressed: () => _finish(),
                          style: TextButton.styleFrom(
                            foregroundColor: GlassPalette.textSecondary,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          child: const Text('Пропустить', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageCtrl,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    _Slide(
                      index: 0,
                      pageOffset: _pageOffset,
                      imagePath: 'assets/images/onboarding_device.png',
                      kicker: 'ЗАПИСЬ',
                      title: 'Все встречи\nв одном месте',
                      body: 'Подключайте диктофон AIREC по Bluetooth, записывайте на микрофон телефона или загружайте аудиофайлы.',
                    ),
                    _Slide(
                      index: 1,
                      pageOffset: _pageOffset,
                      imagePath: 'assets/images/onboarding_protocol.png',
                      kicker: 'ПРОТОКОЛ',
                      title: 'От разговора\nдо готового PDF',
                      body: 'Расшифровка с делением по спикерам, краткое резюме, договорённости и задачи с ответственными.',
                    ),
                    _Slide(
                      index: 2,
                      pageOffset: _pageOffset,
                      imagePath: 'assets/images/onboarding_privacy.png',
                      kicker: 'ПРИВАТНОСТЬ',
                      title: 'Без подписок\nи чужих облаков',
                      body: 'Никаких лимитов на минуты. Записи хранятся на устройстве, а протоколы собирает ваш локальный или рабочий ИИ.',
                    ),
                  ],
                ),
              ),
              // Индикатор шага + кнопки действия
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < 3; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.only(right: 6),
                            width: _page == i ? 24 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: _page == i ? GlassPalette.inkButton : GlassPalette.border,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    if (_page < 2)
                      SizedBox(
                        width: double.infinity,
                        child: _PrimaryPillButton(
                          label: 'Продолжить',
                          icon: Icons.arrow_forward_rounded,
                          onTap: _next,
                        ),
                      )
                    else ...[
                      SizedBox(
                        width: double.infinity,
                        child: _PrimaryPillButton(
                          label: 'Подключить диктофон AIREC',
                          icon: Icons.bluetooth_connected_rounded,
                          onTap: () => _finish(initialTab: 1),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: GlassPill(
                          elevated: false,
                          onTap: () => _finish(initialTab: 0),
                          color: Colors.white.withValues(alpha: 0.8),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: const Center(
                            child: Text(
                              'Начать без диктофона',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: GlassPalette.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _Slide extends StatelessWidget {
  const _Slide({
    required this.index,
    required this.pageOffset,
    required this.imagePath,
    required this.kicker,
    required this.title,
    required this.body,
  });

  final int index;
  final double pageOffset;
  final String imagePath;
  final String kicker;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final delta = (pageOffset - index).clamp(-1.0, 1.0);
    final visibility = (1.0 - delta.abs()).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Чистый 3D-объект по центру: спокойно стоит, плавный параллакс только при свайпе
          Expanded(
            child: Center(
              child: FadeSlideIn(
                offsetY: 14,
                child: Transform.translate(
                  offset: Offset(-delta * 42, 0),
                  child: Transform.scale(
                    scale: 0.92 + 0.08 * visibility,
                    child: Opacity(
                      opacity: (0.35 + 0.65 * visibility).clamp(0.0, 1.0),
                      child: SizedBox(
                        width: 285,
                        height: 285,
                        child: ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (rect) => const RadialGradient(
                            radius: 0.5,
                            stops: [0.7, 1.0],
                            colors: [Colors.white, Colors.transparent],
                          ).createShader(rect),
                          child: Image.asset(
                            imagePath,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.graphic_eq_rounded,
                              size: 88,
                              color: GlassPalette.indigo,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Строгая левосторонняя типографика
          FadeSlideIn(
            delay: const Duration(milliseconds: 90),
            offsetY: 12,
            child: Transform.translate(
              offset: Offset(-delta * 18, 0),
              child: Opacity(
                opacity: (0.25 + 0.75 * visibility).clamp(0.0, 1.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kicker,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.3,
                        color: GlassPalette.indigo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 31,
                        fontWeight: FontWeight.w600,
                        height: 1.14,
                        letterSpacing: -0.7,
                        color: GlassPalette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      body,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.48,
                        color: GlassPalette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _PrimaryPillButton extends StatelessWidget {
  const _PrimaryPillButton({required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: GlassPalette.inkButton,
      borderRadius: BorderRadius.circular(999),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(color: Color(0x22111214), blurRadius: 18, offset: Offset(0, 6)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 19, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
