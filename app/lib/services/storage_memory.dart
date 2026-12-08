import 'dart:typed_data';

import '../models.dart';
import 'storage.dart';

Future<RecordingStorage> open() async => _MemoryStorage();

class _MemoryStorage implements RecordingStorage {
  final _items = <String, Recording>{};

  @override
  Future<List<Recording>> loadAll() async => _items.values.toList();

  @override
  Future<void> save(Recording r) async => _items[r.id] = r;

  @override
  Future<void> delete(String id) async => _items.remove(id);

  @override
  Future<String> saveAudio(String id, String fileName, Uint8List bytes) async => fileName;

  @override
  String? audioPath(Recording r) => null;
}
