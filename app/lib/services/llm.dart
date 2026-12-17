import 'dart:convert';

import 'package:http/http.dart' as http;

import '../format.dart';
import '../models.dart';
import 'settings.dart';

/// Промпт перенесён из прототипа tools/meeting.py — менять синхронно.
const _prompt = '''Ты — секретарь, который пишет протоколы встреч на русском языке.
Ниже расшифровка аудиозаписи с таймкодами [мм:сс] и спикерами. Расшифровка автоматическая и может содержать ошибки распознавания — исправляй очевидные, но не выдумывай фактов, которых нет в тексте.

Верни ТОЛЬКО JSON без пояснений и без markdown, строго такой структуры:
{
  "title": "короткое название встречи, 3-6 слов",
  "summary": "краткое резюме, 3-7 предложений о сути обсуждения",
  "topics": [{"title": "тема", "summary": "краткое содержание", "timecodes": "мм:сс–мм:сс"}],
  "agreements": [{"title": "договорённость или решение", "summary": "краткое содержание"}],
  "tasks": [{"task": "что сделать", "owner": "кто (имя или команда/отдел) или —", "deadline": "срок или —", "timecode": "мм:сс"}],
  "positions": [{"participant": "имя участника или Спикер N", "position": "озвученная позиция, аргумент или точка зрения", "timecode": "мм:сс"}],
  "context": "3-7 предложений о важных деталях, рисках, смысловых акцентах",
  "speakers_count": число_собеседников,
  "quality_comment": "качество записи: шумы, перебивания, неразборчивые места — по признакам в расшифровке"
}
Правила:
- Договорённости — то, что решили или согласовали. Задачи — конкретные действия и поручения. Позиции — важные точки зрения или аргументы отдельных участников (если на встрече обсуждались варианты или мнения).
- Если ответственный или срок не прозвучали — пиши "—", не выдумывай.
- Ответственный — человек, названный в тексте рядом с задачей («Сергей поговорит…» → Сергей), даже если имя
  написано с маленькой буквы или искажено распознаванием. «Спикер N» пиши, только если имени нет совсем.
- Если человек в записи один и пересказывает встречу — имена из его рассказа и есть ответственные.
- Не добавляй в задачи деталей, которых нет в тексте.
- В комментарии о качестве отметь, если в расшифровке видны ошибки распознавания (искажённые слова,
  оборванные фразы, нет начала записи).
- Пустые разделы — пустой список [].

Дата записи: {date}
Расшифровка:
{transcript}
''';

class LlmException implements Exception {
  LlmException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Составляет протокол встречи через OpenAI-совместимый API (/chat/completions).
class LlmClient {
  LlmClient(this.settings, {http.Client? client}) : _http = client ?? http.Client();

  final Settings settings;
  final http.Client _http;

  static String transcriptText(Recording r) => r.utterances
      .map((u) => '[${timecode(u.start)}] ${r.speakerName(u.speaker)}: ${u.text}')
      .join('\n');

  Future<Protocol> makeProtocol(Recording r) async {
    if (!settings.llmConfigured) {
      throw LlmException('Не задан адрес ИИ-сервера (Настройки → ИИ для протоколов)');
    }
    final prompt = _prompt
        .replaceAll('{date}', fullDate(r.recordedAt))
        .replaceAll('{transcript}', transcriptText(r));
    try {
      return Protocol.fromJson(parseJson(await _chat(prompt)));
    } on FormatException {
      return Protocol.fromJson(parseJson(await _chat('$prompt\nВНИМАНИЕ: верни строго валидный JSON.')));
    }
  }

  Future<String> _chat(String prompt) async {
    final base = settings.llmBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final http.Response res;
    try {
      res = await _http
          .post(
            Uri.parse('$base/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              if (settings.llmApiKey.isNotEmpty) 'Authorization': 'Bearer ${settings.llmApiKey}',
            },
            body: jsonEncode({
              'model': settings.llmModel,
              'temperature': 0.2,
              'max_tokens': 4000,
              'messages': [
                {'role': 'user', 'content': prompt},
              ],
            }),
          )
          .timeout(const Duration(minutes: 10));
    } catch (e) {
      throw LlmException('Нет связи с ИИ-сервером $base: $e');
    }
    if (res.statusCode != 200) {
      throw LlmException('ИИ-сервер ответил ${res.statusCode}: ${utf8.decode(res.bodyBytes)}');
    }
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return body['choices'][0]['message']['content'] as String;
  }

  /// Достаёт JSON из ответа модели: убирает `<think>…</think>` и обёртку ` ```json `.
  static Map<String, dynamic> parseJson(String text) {
    text = text.replaceAll(RegExp(r'<think>.*?</think>', dotAll: true), '');
    final m = RegExp(r'\{.*\}', dotAll: true).firstMatch(text);
    if (m == null) throw const FormatException('ИИ не вернул JSON');
    return jsonDecode(m.group(0)!) as Map<String, dynamic>;
  }
}
