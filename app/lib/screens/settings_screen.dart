import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme.dart';

/// Настройки в стиле Liquid Glass: ИИ-сервер для протоколов и фильтр коротких записей.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _url = TextEditingController();
  final _model = TextEditingController();
  final _key = TextEditingController();
  int _minSec = 20;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    final s = StoreScope.of(context).settings;
    _url.text = s.llmBaseUrl;
    _model.text = s.llmModel;
    _key.text = s.llmApiKey;
    _minSec = s.minDurationSec;
    _loaded = true;
  }

  @override
  void dispose() {
    _url.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  void _save() {
    final s = StoreScope.of(context).settings;
    s
      ..llmBaseUrl = _url.text
      ..llmModel = _model.text.isEmpty ? 'default_model' : _model.text
      ..llmApiKey = _key.text
      ..minDurationSec = _minSec;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Настройки сохранены')));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 116),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Настройки',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -0.6,
                    color: GlassPalette.textPrimary,
                  ),
                ),
              ),
              GlassPill(
                onTap: _save,
                color: GlassPalette.indigo.withValues(alpha: 0.35),
                borderColor: GlassPalette.indigo.withValues(alpha: 0.65),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                child: const Text(
                  'Сохранить',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'ИИ ДЛЯ ПРОТОКОЛОВ',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.0, color: GlassPalette.textSecondary),
            ),
          ),
          GlassCard(
            radius: 24,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Любой OpenAI-совместимый сервер: локальный Qwen на Mac в той же Wi‑Fi '
                  '(http://192.168.1.10:8080/v1) или рабочий API.',
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: GlassPalette.textSecondary),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Адрес сервера (Base URL)',
                    hintText: 'http://192.168.1.10:8080/v1',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _model,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Модель',
                    hintText: 'qwen3.6-plus или default_model',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _key,
                  obscureText: true,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'API-ключ (если нужен)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'ИМПОРТ С ДИКТОФОНА',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.0, color: GlassPalette.textSecondary),
            ),
          ),
          GlassCard(
            radius: 24,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Пропускать записи короче', style: TextStyle(fontSize: 14.5)),
                    ),
                    GlassPill(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Text(
                        '$_minSec с',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _minSec.toDouble(),
                  min: 0,
                  max: 60,
                  divisions: 12,
                  activeColor: GlassPalette.indigo,
                  inactiveColor: const Color(0x26FFFFFF),
                  onChanged: (v) => setState(() => _minSec = v.round()),
                ),
                const Text(
                  'Отсеивает случайные короткие записи при включении диктофона.',
                  style: TextStyle(fontSize: 12.5, color: GlassPalette.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
