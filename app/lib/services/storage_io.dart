import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../models.dart';
import 'storage.dart';

Future<RecordingStorage> open() async {
  final docs = await getApplicationDocumentsDirectory();
  final root = Directory('${docs.path}/recordings');
  await root.create(recursive: true);
  return _IoStorage(root);
}

class _IoStorage implements RecordingStorage {
  _IoStorage(this.root);
  final Directory root;

  Directory _dir(String id) => Directory('${root.path}/$id');
  File _meta(String id) => File('${_dir(id).path}/recording.json');

  @override
  Future<List<Recording>> loadAll() async {
    final out = <Recording>[];
    await for (final e in root.list()) {
      if (e is! Directory) continue;
      final f = File('${e.path}/recording.json');
      if (!await f.exists()) continue;
      try {
        out.add(Recording.fromJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>));
      } catch (_) {
        // Повреждённый файл не должен ронять всё приложение.
      }
    }
    return out;
  }

  @override
  Future<void> save(Recording r) async {
    await _dir(r.id).create(recursive: true);
    final tmp = File('${_meta(r.id).path}.tmp');
    await tmp.writeAsString(const JsonEncoder.withIndent(' ').convert(r.toJson()));
    await tmp.rename(_meta(r.id).path);
  }

  @override
  Future<void> delete(String id) async {
    final d = _dir(id);
    if (await d.exists()) await d.delete(recursive: true);
  }

  @override
  Future<String> saveAudio(String id, String fileName, Uint8List bytes) async {
    await _dir(id).create(recursive: true);
    await File('${_dir(id).path}/$fileName').writeAsBytes(bytes, flush: true);
    return fileName;
  }

  @override
  String? audioPath(Recording r) {
    if (r.audioFile == null) return null;
    final f = File('${_dir(r.id).path}/${r.audioFile}');
    return f.existsSync() ? f.path : null;
  }
}
