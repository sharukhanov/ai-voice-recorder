import 'package:shared_preferences/shared_preferences.dart';

/// Настройки приложения. Хранятся на телефоне.
///
/// ИИ для протоколов — любой OpenAI-совместимый сервер:
///  * пилот: Qwen на Mac в той же Wi‑Fi (`mlx_lm.server --host 0.0.0.0 --port 8080`),
///    адрес вида http://192.168.1.10:8080/v1;
///  * потом — рабочий Qwen или облако.
class Settings {
  Settings._(this._p);

  static Future<Settings> load() async => Settings._(await SharedPreferences.getInstance());

  final SharedPreferences _p;

  String get llmBaseUrl => _p.getString('llm_base_url') ?? '';
  set llmBaseUrl(String v) => _p.setString('llm_base_url', v.trim());

  String get llmModel => _p.getString('llm_model') ?? 'default_model';
  set llmModel(String v) => _p.setString('llm_model', v.trim());

  String get llmApiKey => _p.getString('llm_api_key') ?? '';
  set llmApiKey(String v) => _p.setString('llm_api_key', v.trim());

  /// Адрес сервера расшифровки Whisper (для режима «Внешний сервер»).
  String get whisperBaseUrl => _p.getString('whisper_base_url') ?? '';
  set whisperBaseUrl(String v) => _p.setString('whisper_base_url', v.trim());

  /// Режим обработки ИИ: true — локальные модели на телефоне (офлайн), false — внешний сервер.
  bool get useOnDeviceAi => _p.getBool('use_on_device_ai') ?? false;
  set useOnDeviceAi(bool v) => _p.setBool('use_on_device_ai', v);

  bool get llmConfigured => llmBaseUrl.isNotEmpty;

  /// Пропускать записи короче N секунд (случайные включения диктофона).
  int get minDurationSec => _p.getInt('min_duration_sec') ?? 20;
  set minDurationSec(int v) => _p.setInt('min_duration_sec', v);

  bool get demoAdded => _p.getBool('demo_added') ?? false;
  set demoAdded(bool v) => _p.setBool('demo_added', v);

  bool get onboardingSeen => _p.getBool('onboarding_seen') ?? false;
  set onboardingSeen(bool v) => _p.setBool('onboarding_seen', v);
}
