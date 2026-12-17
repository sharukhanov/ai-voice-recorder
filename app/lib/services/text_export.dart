import '../format.dart';
import '../models.dart';

/// Текст для «Копировать / Поделиться».
class TextExport {
  static String transcript(Recording r) => r.groupedUtterances
      .map((u) => '${r.speakerName(u.speaker)} [${timecode(u.start)} – ${timecode(u.end)}]\n${u.text}')
      .join('\n\n');

  static String protocol(Recording r) {
    final p = r.protocol;
    if (p == null) return transcript(r);
    final b = StringBuffer()
      ..writeln(p.title.isEmpty ? 'Запись встречи' : p.title)
      ..writeln('${fullDate(r.recordedAt)} · ${timecode(r.duration)}')
      ..writeln()
      ..writeln('Кратко')
      ..writeln(p.summary);
    if (p.agreements.isNotEmpty) {
      b
        ..writeln()
        ..writeln('Договорённости');
      for (final a in p.agreements) {
        b.writeln('• ${a.title}${a.summary.isEmpty ? '' : ' — ${a.summary}'}');
      }
    }
    if (p.tasks.isNotEmpty) {
      b
        ..writeln()
        ..writeln('Задачи');
      for (final t in p.tasks) {
        final who = [t.owner, t.deadline].where((s) => s.isNotEmpty && s != '—').join(', ');
        b.writeln('• ${t.task}${who.isEmpty ? '' : ' ($who)'}');
      }
    }
    if (p.context.isNotEmpty) {
      b
        ..writeln()
        ..writeln('Контекст')
        ..writeln(p.context);
    }
    return b.toString().trim();
  }
}
