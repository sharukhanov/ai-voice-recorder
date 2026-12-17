import 'package:flutter/foundation.dart';

import 'demo.dart';
import 'format.dart';
import 'models.dart';
import 'services/llm.dart';
import 'services/settings.dart';
import 'services/storage.dart';
import 'services/transcriber.dart';

/// Файл, выбранный для импорта (с диктофона через «Файлы»).
class ImportFile {
  ImportFile(this.name, this.size, this.read);
  final String name;
  final int size;
  final Future<Uint8List> Function() read;
}

class ImportResult {
  int added = 0, duplicates = 0, tooShort = 0, unsupported = 0;

  String get message {
    final parts = <String>[
      if (added > 0) 'добавлено: $added',
      if (duplicates > 0) 'уже были: $duplicates',
      if (tooShort > 0) 'пропущено коротких: $tooShort',
      if (unsupported > 0) 'не аудио диктофона: $unsupported',
    ];
    return parts.isEmpty ? 'Ничего не выбрано' : parts.join(' · ');
  }
}

/// Все записи и их обработка: импорт → расшифровка → протокол.
class RecordingStore extends ChangeNotifier {
  RecordingStore(this.settings, this.storage, {Transcriber? transcriber, LlmClient? llm})
      : transcriber = transcriber ?? TranscriberNotReady(),
        llm = llm ?? LlmClient(settings);

  final Settings settings;
  final RecordingStorage storage;
  final Transcriber transcriber;
  final LlmClient llm;

  final List<Recording> _items = [];

  /// Сначала новые.
  List<Recording> get recordings => List.unmodifiable(_items);

  Recording? byId(String id) => _items.where((r) => r.id == id).firstOrNull;

  Future<void> init() async {
    _items.addAll(await storage.loadAll());
    if (!settings.demoAdded || (kIsWeb && byId(demoRecording().id) == null)) {
      for (final r in demoRecordings()) {
        await _put(r);
      }
      settings.demoAdded = true;
    }
    _sort();
    notifyListeners();
    for (final r in _items.where((r) => r.status == RecordingStatus.imported)) {
      process(r);
    }
  }

  /// Длительность по размеру файла: .ops — 4000 Б/с, WAV 16 кГц — 32000 Б/с,
  /// для сжатых аудио с телефона (.m4a, .mp3, .aac, .ogg) — приблизительная оценка.
  static double? durationFromSize(String name, int size) {
    final ext = name.split('.').last.toLowerCase();
    if (ext == 'ops') return size / 4000;
    if (ext == 'wav') return (size - 44).clamp(0, size) / 32000;
    if (const {'m4a', 'mp3', 'aac', 'ogg', 'opus'}.contains(ext)) return (size / 16000).clamp(1, 36000);
    return null;
  }

  Future<ImportResult> importFiles(
    List<ImportFile> files, {
    RecordingSource source = RecordingSource.files,
  }) async {
    final res = ImportResult();
    final added = <Recording>[];
    for (final f in files) {
      final dur = durationFromSize(f.name, f.size);
      if (dur == null) {
        res.unsupported++;
        continue;
      }
      final id = f.name.substring(0, f.name.lastIndexOf('.'));
      if (byId(id) != null) {
        res.duplicates++;
        continue;
      }
      if (dur < settings.minDurationSec) {
        res.tooShort++;
        continue;
      }
      final audio = await storage.saveAudio(id, f.name, await f.read());
      final r = Recording(
        id: id,
        recordedAt: dateFromRecorderName(id) ?? DateTime.now(),
        duration: dur,
        audioFile: audio,
        source: source,
      );
      await _put(r);
      added.add(r);
      res.added++;
    }
    _sort();
    notifyListeners();
    for (final r in added) {
      process(r);
    }
    return res;
  }

  /// Доводит запись до конца, насколько возможно: расшифровка, затем протокол.
  Future<void> process(Recording r) async {
    if (r.status.busy) return;
    try {
      if (r.utterances.isEmpty) {
        final path = storage.audioPath(r);
        if (!transcriber.available || path == null) return; // ждёт, пока расшифровка станет доступна
        await _setStatus(r, RecordingStatus.transcribing);
        r.utterances = await transcriber.transcribe(path);
      }
      if (r.protocol == null && settings.llmConfigured && r.utterances.isNotEmpty) {
        await _setStatus(r, RecordingStatus.summarizing);
        r.protocol = await llm.makeProtocol(r);
      }
      r.error = null;
      await _setStatus(r, r.utterances.isEmpty ? RecordingStatus.imported : RecordingStatus.ready);
    } catch (e) {
      r.error = '$e';
      await _setStatus(r, RecordingStatus.failed);
    }
  }

  /// Пересоздать протокол (например, после переименования спикеров).
  Future<void> regenerateProtocol(Recording r) async {
    r.protocol = null;
    r.status = RecordingStatus.imported;
    await process(r);
  }

  Future<void> renameRecording(Recording r, String title) async {
    final trimmed = title.trim();
    r.customTitle = trimmed.isEmpty ? null : trimmed;
    await storage.save(r);
    notifyListeners();
  }

  Future<void> renameSpeaker(Recording r, int speaker, String name) async {
    name = name.trim();
    if (name.isEmpty || name == 'Спикер $speaker') {
      r.speakerNames.remove(speaker);
    } else {
      r.speakerNames[speaker] = name;
    }
    await storage.save(r);
    notifyListeners();
  }

  Future<void> delete(Recording r) async {
    _items.remove(r);
    await storage.delete(r.id);
    notifyListeners();
  }

  Future<void> _setStatus(Recording r, RecordingStatus s) async {
    r.status = s;
    await storage.save(r);
    notifyListeners();
  }

  Future<void> _put(Recording r) async {
    _items.removeWhere((e) => e.id == r.id);
    _items.add(r);
    await storage.save(r);
  }

  void _sort() => _items.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
}
