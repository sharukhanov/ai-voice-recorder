import 'package:material_ui/material_ui.dart';

import '../main.dart';

/// Настройки: ИИ-сервер для протоколов и фильтр коротких записей.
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
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Сохранить')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('ИИ для протоколов', style: t.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Любой OpenAI-совместимый сервер: локальный Qwen на Mac в той же Wi‑Fi '
            '(например, http://192.168.1.10:8080/v1) или рабочий API.',
            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Адрес сервера (Base URL)',
              hintText: 'http://192.168.1.10:8080/v1',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _model,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Модель',
              hintText: 'qwen3.6-plus или default_model',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _key,
            obscureText: true,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'API-ключ (если нужен)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 28),
          Text('Импорт с диктофона', style: t.textTheme.titleMedium),
          const SizedBox(height: 6),
          Row(
            children: [
              const Expanded(child: Text('Пропускать записи короче')),
              Text('$_minSec с', style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          Slider(
            value: _minSec.toDouble(),
            min: 0,
            max: 60,
            divisions: 12,
            label: '$_minSec с',
            onChanged: (v) => setState(() => _minSec = v.round()),
          ),
          Text(
            'Помогает отсеять случайные короткие записи при включении диктофона.',
            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
