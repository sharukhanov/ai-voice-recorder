import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../format.dart';
import '../models.dart';

/// PDF по шаблону docs/SUMMARY_TEMPLATE.md (как render_pdf в tools/meeting.py).
class PdfExport {
  static Future<List<int>> build(Recording r) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf'));

    const ink = PdfColor.fromInt(0xff1d1d1f);
    const muted = PdfColor.fromInt(0xff6e6e73);
    const line = PdfColor.fromInt(0xffd2d2d7);
    const accent = PdfColor.fromInt(0xfff5f5f7);

    final body = pw.TextStyle(font: regular, fontBold: bold, fontSize: 10, lineSpacing: 3, color: ink);
    final small = body.copyWith(fontSize: 9);
    final h1 = body.copyWith(font: bold, fontSize: 18);
    final h2 = body.copyWith(font: bold, fontSize: 13);
    final meta = body.copyWith(color: muted);
    final spk = small.copyWith(font: bold, color: muted);

    String dash(String s) => s.trim().isEmpty ? '—' : s;
    pw.Widget heading(String t) =>
        pw.Padding(padding: const pw.EdgeInsets.only(top: 14, bottom: 6), child: pw.Text(t, style: h2));
    pw.Widget table(List<String> head, List<List<String>> rows, List<double> flex) {
      if (rows.isEmpty) return pw.Text('—', style: body);
      return pw.TableHelper.fromTextArray(
        headers: head,
        data: rows,
        headerStyle: small.copyWith(font: bold),
        cellStyle: small,
        headerDecoration: const pw.BoxDecoration(color: accent),
        border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: line, width: 0.5)),
        cellAlignment: pw.Alignment.topLeft,
        headerAlignment: pw.Alignment.topLeft,
        columnWidths: {for (var i = 0; i < flex.length; i++) i: pw.FlexColumnWidth(flex[i])},
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      );
    }

    final p = r.protocol;
    final title = (p?.title.isNotEmpty ?? false) ? p!.title : 'Запись встречи';
    final content = <pw.Widget>[
      pw.Text(title, style: h1),
      pw.SizedBox(height: 4),
      pw.Text('${fullDate(r.recordedAt)} · ${timecode(r.duration)} · спикеров: ${r.speakersCount}', style: meta),
      pw.SizedBox(height: 6),
    ];

    if (p == null) {
      content.add(pw.Text('Протокол ещё не сформирован. Ниже — полный текст расшифровки.', style: meta));
    } else {
      var i = 0;
      String n() => '${++i}';
      content
        ..add(heading('1. Краткое резюме'))
        ..add(pw.Text(dash(p.summary), style: body))
        ..add(heading('2. Основные темы обсуждения'))
        ..add(table(['№', 'Тема', 'Краткое содержание', 'Таймкоды'],
            [for (final t in p.topics) [n(), t.title, t.summary, t.timecodes]], [1, 4.5, 9, 2.5]));
      i = 0;
      content
        ..add(heading('3. Договорённости и решения'))
        ..add(table(['№', 'Договорённость', 'Краткое содержание'],
            [for (final a in p.agreements) [n(), a.title, a.summary]], [1, 6, 10]));
      i = 0;
      content
        ..add(heading('4. Поручения и задачи'))
        ..add(table(['№', 'Задача / поручение', 'Ответственный', 'Срок', 'Таймкод'],
            [for (final t in p.tasks) [n(), t.task, dash(t.owner), dash(t.deadline), dash(t.timecode)]],
            [1, 7.5, 3.5, 3, 2]));
      if (p.positions.isNotEmpty) {
        i = 0;
        content
          ..add(heading('5. Позиции участников'))
          ..add(table(['№', 'Участник', 'Позиция', 'Таймкод'],
              [for (final pos in p.positions) [n(), dash(pos.participant), dash(pos.position), dash(pos.timecode)]],
              [1, 4, 10, 2]));
      }
      final offset = p.positions.isNotEmpty ? 1 : 0;
      content
        ..add(heading('${5 + offset}. Контекст'))
        ..add(pw.Text(dash(p.context), style: body))
        ..add(heading('${6 + offset}. Карточка записи'))
        ..add(pw.Text('Дата записи: ${fullDate(r.recordedAt)}', style: body))
        ..add(pw.Text('Длительность: ${timecode(r.duration)}', style: body))
        ..add(pw.Text('Количество спикеров: ${p.speakersCount ?? r.speakersCount}', style: body))
        ..add(pw.Text('Комментарий по качеству: ${dash(p.qualityComment)}', style: body));
    }

    final trNum = p == null ? '' : '${p.positions.isNotEmpty ? 8 : 7}. ';
    content.add(heading('$trNum' 'Полный текст расшифровки'));
    for (final u in r.utterances) {
      content
        ..add(pw.Padding(
            padding: const pw.EdgeInsets.only(top: 6),
            child: pw.Text('${r.speakerName(u.speaker)} · ${timecode(u.start)}', style: spk)))
        ..add(pw.Text(u.text, style: body));
    }

    final doc = pw.Document(title: title);
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.copyWith(
          marginLeft: 20 * PdfPageFormat.mm,
          marginRight: 20 * PdfPageFormat.mm,
          marginTop: 18 * PdfPageFormat.mm,
          marginBottom: 18 * PdfPageFormat.mm),
      build: (_) => content,
    ));
    return doc.save();
  }

  /// Имя файла: 2026-11-21_1617 Название.pdf
  static String fileName(Recording r) {
    final d = r.recordedAt;
    final t = (r.protocol?.title ?? '').replaceAll(RegExp(r'[\\/:*?"<>|]'), '').trim();
    final base = '${d.year}-${two(d.month)}-${two(d.day)}_${two(d.hour)}${two(d.minute)}';
    return t.isEmpty ? '$base.pdf' : '$base $t.pdf';
  }
}
