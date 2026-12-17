import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme.dart';
import 'onboarding_screen.dart';

/// Настройки в стиле Craft Docs: сгруппированные белые карточки,
/// подключение AIREC, выбор режима ИИ («Внешний сервер» / «На телефоне офлайн») и фильтр импорта.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.onSelectTab,
    this.onImportFiles,
    this.importing = false,
  });

  final void Function(int tab)? onSelectTab;
  final VoidCallback? onImportFiles;
  final bool importing;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _whisperUrl = TextEditingController();
  final _url = TextEditingController();
  final _model = TextEditingController();
  final _key = TextEditingController();
  int _minSec = 20;
  bool _useOnDevice = false;
  bool _loaded = false;
  bool _bleExpanded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    final s = StoreScope.of(context).settings;
    _whisperUrl.text = s.whisperBaseUrl;
    _url.text = s.llmBaseUrl;
    _model.text = s.llmModel;
    _key.text = s.llmApiKey;
    _minSec = s.minDurationSec;
    _useOnDevice = s.useOnDeviceAi;
    _loaded = true;
  }

  @override
  void dispose() {
    _whisperUrl.dispose();
    _url.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  void _save() {
    final s = StoreScope.of(context).settings;
    s
      ..useOnDeviceAi = _useOnDevice
      ..whisperBaseUrl = _whisperUrl.text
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
          // Открытая чистая шапка (Atoms / Craft)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Настройки', style: GlassPalette.serif(size: 30, height: 1.1)),
                    const SizedBox(height: 3),
                    const Text(
                      'Диктофон и обработка ИИ',
                      style: TextStyle(fontSize: 13.5, color: GlassPalette.textSecondary),
                    ),
                  ],
                ),
              ),
              Material(
                color: GlassPalette.inkButton,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _save,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    child: Text(
                      'Сохранить',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 1. Диктофон AIREC
          const _SectionLabel('ДИКТОФОН AIREC'),
          GlassCard(
            radius: 22,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 58,
                        height: 58,
                        color: GlassPalette.bg,
                        child: Image.asset(
                          'assets/images/onboarding_device.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(Icons.mic_none_rounded, size: 28, color: GlassPalette.indigo),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'AIREC Recorder',
                            style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: GlassPalette.textMuted),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Bluetooth · Не подключён',
                                style: TextStyle(fontSize: 12.5, color: GlassPalette.textSecondary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Формат .ops · 16 кГц Opus',
                            style: TextStyle(fontSize: 11.5, color: GlassPalette.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Память диктофона (обновляется по Bluetooth; сейчас показан пример с AIREC 16 ГБ)
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: GlassPalette.bg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.sd_storage_outlined, size: 16, color: GlassPalette.textSecondary),
                          SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'Свободно на диктофоне',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: GlassPalette.textSecondary),
                            ),
                          ),
                          Text(
                            '14,9 ГБ из 16 ГБ',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: GlassPalette.textPrimary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: const LinearProgressIndicator(
                          value: 1.1 / 16.0,
                          minHeight: 6,
                          backgroundColor: GlassPalette.surfaceTint,
                          valueColor: AlwaysStoppedAnimation<Color>(GlassPalette.inkButton),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Занято 1,1 ГБ · обновляется при подключении по Bluetooth',
                        style: TextStyle(fontSize: 11.5, color: GlassPalette.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: GlassPalette.inkButton,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Поиск AIREC по Bluetooth подключим после сборки в Xcode')),
                      );
                    },
                    icon: const Icon(Icons.bluetooth_searching_rounded, size: 18),
                    label: const Text('Подключить по Bluetooth', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                if (widget.onImportFiles != null) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: GlassPalette.textSecondary,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: widget.importing ? null : widget.onImportFiles,
                      icon: widget.importing
                          ? const SizedBox.square(dimension: 15, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.folder_open_rounded, size: 17),
                      label: const Text('Загрузить файлы вручную (.ops / .wav)'),
                    ),
                  ),
                ],
                const Divider(height: 16),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _bleExpanded = !_bleExpanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Параметры устройства по Bluetooth',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: GlassPalette.textPrimary),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: GlassPalette.surfaceSubtle,
                          ),
                          child: const Text(
                            'Скоро',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: GlassPalette.textSecondary),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          _bleExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                          color: GlassPalette.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_bleExpanded) ...[
                  const SizedBox(height: 8),
                  const _DeviceSpecRow(icon: Icons.graphic_eq_rounded, title: 'Чувствительность микрофона', value: '1–5'),
                  const _DeviceSpecRow(icon: Icons.power_settings_new_rounded, title: 'Запись при включении', value: 'Boot rec'),
                  const _DeviceSpecRow(icon: Icons.timer_outlined, title: 'Автовыключение', value: '30 мин'),
                  const _DeviceSpecRow(icon: Icons.schedule_rounded, title: 'Синхронизация часов', value: 'авто'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 2. ИИ: выбор режима — Внешний сервер (Whisper + Qwen) или На телефоне (офлайн)
          const _SectionLabel('РАСШИФРОВКА И ПРОТОКОЛЫ'),
          GlassCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Переключатель режима
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: GlassPalette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    children: [
                      _ModeOption(
                        label: 'Внешний сервер',
                        active: !_useOnDevice,
                        onTap: () => setState(() => _useOnDevice = false),
                      ),
                      _ModeOption(
                        label: 'На телефоне (офлайн)',
                        active: _useOnDevice,
                        onTap: () => setState(() => _useOnDevice = true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (!_useOnDevice) ...[
                  const Text(
                    'Подключение к вашему серверу с Whisper (расшифровка) и Qwen (протоколы).',
                    style: TextStyle(fontSize: 12.5, height: 1.4, color: GlassPalette.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _whisperUrl,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Сервер расшифровки (Whisper URL)',
                      hintText: 'http://192.168.1.10:8000/v1',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _url,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Сервер протоколов (Qwen Base URL)',
                      hintText: 'http://192.168.1.10:8080/v1',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _model,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Модель Qwen',
                      hintText: 'qwen3.6-plus или default_model',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _key,
                    obscureText: true,
                    autocorrect: false,
                    decoration: const InputDecoration(labelText: 'API-ключ (если нужен)'),
                  ),
                ] else ...[
                  const Text(
                    'Модели скачиваются прямо на iPhone — работает без интернета и без сервера.',
                    style: TextStyle(fontSize: 12.5, height: 1.4, color: GlassPalette.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  _OfflineModelRow(
                    title: 'Whisper + деление спикеров',
                    subtitle: 'Расшифровка речи · ~650 МБ',
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Скачивание локальных моделей подключим на сборке iOS')),
                    ),
                  ),
                  const Divider(height: 18),
                  _OfflineModelRow(
                    title: 'Qwen (протоколирование)',
                    subtitle: 'Саммари, решения, задачи · ~2.8 ГБ',
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Скачивание локальных моделей подключим на сборке iOS')),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 3. Фильтр коротких записей
          const _SectionLabel('ИМПОРТ ЗАПИСЕЙ'),
          GlassCard(
            radius: 22,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Пропускать записи короче', style: TextStyle(fontSize: 14.5)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: GlassPalette.surfaceSubtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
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
                  activeColor: GlassPalette.inkButton,
                  inactiveColor: GlassPalette.border,
                  onChanged: (v) => setState(() => _minSec = v.round()),
                ),
                const Text(
                  'Отсеивает случайные короткие записи при включении диктофона.',
                  style: TextStyle(fontSize: 12.5, color: GlassPalette.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 4. О приложении
          const _SectionLabel('О ПРИЛОЖЕНИИ'),
          GlassCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            onTap: () async {
              final tab = await Navigator.push<int>(
                context,
                MaterialPageRoute(builder: (_) => const OnboardingScreen(replay: true)),
              );
              if (tab != null && widget.onSelectTab != null) {
                widget.onSelectTab!(tab);
              }
            },
            child: const Row(
              children: [
                Icon(Icons.auto_awesome_outlined, size: 19, color: GlassPalette.textSecondary),
                SizedBox(width: 12),
                Expanded(
                  child: Text('Показать онбординг заново', style: TextStyle(fontSize: 14.5)),
                ),
                Icon(Icons.chevron_right_rounded, color: GlassPalette.textMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? Colors.white : Colors.transparent,
            boxShadow: active
                ? const [BoxShadow(color: Color(0x0E141518), blurRadius: 8, offset: Offset(0, 2))]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? GlassPalette.textPrimary : GlassPalette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineModelRow extends StatelessWidget {
  const _OfflineModelRow({required this.title, required this.subtitle, required this.onTap});
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 12.5, color: GlassPalette.textSecondary)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: GlassPalette.surfaceSubtle,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              child: Text('Скачать', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary)),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.7,
          color: GlassPalette.textSecondary,
        ),
      ),
    );
  }
}

class _DeviceSpecRow extends StatelessWidget {
  const _DeviceSpecRow({required this.icon, required this.title, required this.value});
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: GlassPalette.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 13.5, color: GlassPalette.textPrimary)),
          ),
          Text(value, style: const TextStyle(fontSize: 12.5, color: GlassPalette.textMuted)),
        ],
      ),
    );
  }
}
