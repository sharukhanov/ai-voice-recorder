import '../models.dart';

/// Расшифровка записи в реплики по спикерам.
///
/// План (docs/PRODUCT.md): на телефоне через sherpa-onnx — Whisper + деление по голосам
/// (те же модели, что в прототипе на Mac). Подключим следующим шагом, когда будет Xcode
/// и можно проверять на iPhone. Пока — заглушка, которая честно говорит, что расшифровки нет.
abstract class Transcriber {
  bool get available;

  /// [audioPath] — .ops (сырой Opus 16 кГц, см. docs/RESEARCH.md) или WAV 16 кГц моно.
  Future<List<Utterance>> transcribe(String audioPath, {int? speakers});
}

class TranscriberNotReady implements Transcriber {
  @override
  bool get available => false;

  @override
  Future<List<Utterance>> transcribe(String audioPath, {int? speakers}) =>
      throw UnsupportedError('Расшифровка на телефоне появится в следующей версии');
}
