import 'dart:typed_data';

import '../models.dart';
import 'storage_memory.dart' if (dart.library.io) 'storage_io.dart' as impl;

/// Где лежат записи: на телефоне — папка приложения (`recordings/<id>/`),
/// в браузере (просмотр интерфейса без iPhone) — только в памяти.
abstract class RecordingStorage {
  static Future<RecordingStorage> open() => impl.open();

  Future<List<Recording>> loadAll();
  Future<void> save(Recording r);
  Future<void> delete(String id);

  /// Сохраняет аудио в папку записи, возвращает имя файла.
  Future<String> saveAudio(String id, String fileName, Uint8List bytes);

  /// Полный путь к аудио для плеера/расшифровки (null — нет файла).
  String? audioPath(Recording r);
}
