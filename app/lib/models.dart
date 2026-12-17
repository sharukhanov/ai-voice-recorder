/// Модель данных: запись с диктофона, расшифровка по спикерам и протокол.
///
/// Форматы совпадают с прототипом на Mac (tools/meeting.py):
/// transcript.json → utterances, protocol.json → Protocol.
library;

/// Реплика: отрезок речи одного спикера.
class Utterance {
  Utterance({required this.start, required this.end, required this.speaker, required this.text});

  final double start;
  final double end;
  final int speaker; // с 1
  final String text;

  factory Utterance.fromJson(Map<String, dynamic> j) => Utterance(
        start: (j['start'] as num).toDouble(),
        end: (j['end'] as num).toDouble(),
        speaker: (j['speaker'] as num).toInt(),
        text: j['text'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {'start': start, 'end': end, 'speaker': speaker, 'text': text};
}

class Topic {
  Topic({required this.title, required this.summary, required this.timecodes});
  final String title, summary, timecodes;

  factory Topic.fromJson(Map<String, dynamic> j) =>
      Topic(title: _s(j['title']), summary: _s(j['summary']), timecodes: _s(j['timecodes']));
  Map<String, dynamic> toJson() => {'title': title, 'summary': summary, 'timecodes': timecodes};
}

class Agreement {
  Agreement({required this.title, required this.summary});
  final String title, summary;

  factory Agreement.fromJson(Map<String, dynamic> j) =>
      Agreement(title: _s(j['title']), summary: _s(j['summary']));
  Map<String, dynamic> toJson() => {'title': title, 'summary': summary};
}

class TaskItem {
  TaskItem({required this.task, required this.owner, required this.deadline, required this.timecode});
  final String task, owner, deadline, timecode;

  factory TaskItem.fromJson(Map<String, dynamic> j) => TaskItem(
      task: _s(j['task']), owner: _s(j['owner']), deadline: _s(j['deadline']), timecode: _s(j['timecode']));
  Map<String, dynamic> toJson() => {'task': task, 'owner': owner, 'deadline': deadline, 'timecode': timecode};
}

class ParticipantPosition {
  ParticipantPosition({required this.participant, required this.position, this.timecode = ''});
  final String participant, position, timecode;

  factory ParticipantPosition.fromJson(Map<String, dynamic> j) => ParticipantPosition(
        participant: _s(j['participant']),
        position: _s(j['position']),
        timecode: _s(j['timecode']),
      );
  Map<String, dynamic> toJson() => {'participant': participant, 'position': position, 'timecode': timecode};
}

/// Протокол встречи по шаблону docs/SUMMARY_TEMPLATE.md.
class Protocol {
  Protocol({
    required this.title,
    required this.summary,
    required this.topics,
    required this.agreements,
    required this.tasks,
    this.positions = const [],
    required this.context,
    this.speakersCount,
    this.qualityComment = '',
  });

  final String title;
  final String summary;
  final List<Topic> topics;
  final List<Agreement> agreements;
  final List<TaskItem> tasks;
  final List<ParticipantPosition> positions;
  final String context;
  final int? speakersCount;
  final String qualityComment;

  factory Protocol.fromJson(Map<String, dynamic> j) => Protocol(
        title: _s(j['title']),
        summary: _s(j['summary']),
        topics: _list(j['topics']).map(Topic.fromJson).toList(),
        agreements: _list(j['agreements']).map(Agreement.fromJson).toList(),
        tasks: _list(j['tasks']).map(TaskItem.fromJson).toList(),
        positions: _list(j['positions']).map(ParticipantPosition.fromJson).toList(),
        context: _s(j['context']),
        speakersCount: (j['speakers_count'] as num?)?.toInt(),
        qualityComment: _s(j['quality_comment']),
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'summary': summary,
        'topics': topics.map((e) => e.toJson()).toList(),
        'agreements': agreements.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'positions': positions.map((e) => e.toJson()).toList(),
        'context': context,
        'speakers_count': speakersCount,
        'quality_comment': qualityComment,
      };
}

/// Откуда пришла запись.
enum RecordingSource {
  airec('Диктофон AIREC'),
  phone('Запись на телефоне'),
  files('Аудиофайл');

  const RecordingSource(this.label);
  final String label;
}

/// Этап обработки записи.
enum RecordingStatus {
  /// Скачана с диктофона, ждёт расшифровки.
  imported('Ждёт расшифровки'),
  transcribing('Расшифровка…'),
  summarizing('Готовлю протокол…'),
  ready('Готово'),
  failed('Ошибка');

  const RecordingStatus(this.label);
  final String label;

  bool get busy => this == transcribing || this == summarizing;
}

class Recording {
  Recording({
    required this.id,
    required this.recordedAt,
    required this.duration,
    this.audioFile,
    this.customTitle,
    this.utterances = const [],
    this.protocol,
    this.status = RecordingStatus.imported,
    this.source = RecordingSource.airec,
    this.error,
    Map<int, String>? speakerNames,
  }) : speakerNames = speakerNames ?? {};

  /// Имя исходного файла без расширения, например 20261121161707.
  final String id;
  final DateTime recordedAt;

  /// Длительность, секунды.
  final double duration;

  /// Имя аудиофайла в папке записи (.ops или .wav).
  final String? audioFile;

  /// Заголовок, заданный пользователем вручную (имеет приоритет над заголовком от ИИ).
  String? customTitle;

  List<Utterance> utterances;
  Protocol? protocol;
  RecordingStatus status;
  final RecordingSource source;
  String? error;

  /// Имена спикеров, которые задал пользователь: 1 → «Андрей».
  final Map<int, String> speakerNames;

  String speakerName(int n) => speakerNames[n] ?? 'Спикер $n';

  int get speakersCount => utterances.map((u) => u.speaker).toSet().length;

  /// Склеивает подряд идущие реплики одного спикера в единые интервалы `start – end`
  /// (если между ними нет паузы >15 с и блок короче ~3 минут), чтобы не дробить речь по секундам.
  List<Utterance> get groupedUtterances {
    if (utterances.isEmpty) return const [];
    final out = <Utterance>[];
    for (final u in utterances) {
      if (out.isNotEmpty &&
          out.last.speaker == u.speaker &&
          (u.start - out.last.end) <= 15 &&
          (u.end - out.last.start) <= 180) {
        final prev = out.removeLast();
        out.add(Utterance(
          start: prev.start,
          end: u.end > prev.end ? u.end : prev.end,
          speaker: prev.speaker,
          text: '${prev.text}\n\n${u.text}',
        ));
      } else {
        out.add(u);
      }
    }
    return out;
  }

  /// Отображаемый заголовок: ручной → от ИИ → запасной.
  String displayTitle(String fallback) {
    if (customTitle != null && customTitle!.trim().isNotEmpty) return customTitle!.trim();
    if (protocol != null && protocol!.title.trim().isNotEmpty) return protocol!.title.trim();
    return fallback;
  }

  /// Первая строка текста для списка.
  String get preview => utterances.isEmpty ? '' : utterances.first.text;

  /// Краткое саммари для карточки в списке (если протокола ещё нет — начало расшифровки).
  String get cardSummary => (protocol?.summary.isNotEmpty ?? false) ? protocol!.summary : preview;

  factory Recording.fromJson(Map<String, dynamic> j) => Recording(
        id: j['id'] as String,
        recordedAt: DateTime.parse(j['recorded_at'] as String),
        duration: (j['duration'] as num).toDouble(),
        audioFile: j['audio_file'] as String?,
        customTitle: j['custom_title'] as String?,
        utterances: _list(j['utterances']).map(Utterance.fromJson).toList(),
        protocol: j['protocol'] == null ? null : Protocol.fromJson(j['protocol'] as Map<String, dynamic>),
        status: RecordingStatus.values.asNameMap()[j['status']] ?? RecordingStatus.imported,
        source: RecordingSource.values.asNameMap()[j['source']] ?? RecordingSource.airec,
        error: j['error'] as String?,
        speakerNames: (j['speaker_names'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(int.parse(k), v as String)),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'recorded_at': recordedAt.toIso8601String(),
        'duration': duration,
        'audio_file': audioFile,
        'custom_title': customTitle,
        'utterances': utterances.map((u) => u.toJson()).toList(),
        'protocol': protocol?.toJson(),
        // Незавершённая обработка после перезапуска начинается заново.
        'status': (status.busy ? RecordingStatus.imported : status).name,
        'source': source.name,
        'error': error,
        'speaker_names': speakerNames.map((k, v) => MapEntry('$k', v)),
      };
}

String _s(Object? v) => v == null ? '' : '$v';

List<Map<String, dynamic>> _list(Object? v) =>
    v is List ? v.whereType<Map<String, dynamic>>().toList() : const [];
