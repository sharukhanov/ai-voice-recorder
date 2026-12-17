import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../format.dart';
import '../main.dart';
import '../models.dart';
import '../services/pdf_export.dart';
import '../services/text_export.dart';
import '../theme.dart';
import 'player_bar.dart';

/// Экран записи: плеер, переключатель Текст · Кратко · Протокол,
/// цветные бейджи спикеров, структурированное саммари, протокол с позициями участников и PDF.
class RecordingScreen extends StatefulWidget {
  const RecordingScreen({super.key, required this.id});
  final String id;

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen> {
  AudioPlayer? _player;
  String? _loadedAudioPath;
  bool _exportingPdf = false;
  int _tab = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initPlayerIfNeeded();
  }

  Future<void> _initPlayerIfNeeded() async {
    final store = StoreScope.of(context);
    final r = store.byId(widget.id);
    if (r == null) return;
    final path = store.storage.audioPath(r);
    if (path == null || !path.toLowerCase().endsWith('.wav') || path == _loadedAudioPath) return;
    _loadedAudioPath = path;
    final p = _player ??= AudioPlayer();
    try {
      await p.setFilePath(path);
      if (mounted) setState(() {});
    } catch (_) {
      // Если файл не удалось открыть, оставляем плеер неактивным.
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _renameTitle(Recording r) async {
    final store = StoreScope.of(context);
    final current = r.displayTitle('');
    final ctrl = TextEditingController(text: current);
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Название записи'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Введите название встречи'),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          if (r.customTitle != null && r.protocol?.title.isNotEmpty == true)
            TextButton(onPressed: () => Navigator.pop(c, ''), child: const Text('Сбросить')),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Сохранить')),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null) {
      await store.renameRecording(r, result);
    }
  }

  Future<void> _renameSpeaker(Recording r, int speaker) async {
    final store = StoreScope.of(context);
    final ctrl = TextEditingController(text: r.speakerNames[speaker] ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Имя для «Спикер $speaker»'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Например, Андрей'),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Сохранить')),
        ],
      ),
    );
    ctrl.dispose();
    if (name != null) {
      await store.renameSpeaker(r, speaker, name);
    }
  }

  Future<void> _sharePdf(Recording r) async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = Uint8List.fromList(await PdfExport.build(r));
      await Printing.sharePdf(bytes: bytes, filename: PdfExport.fileName(r));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Не удалось сформировать PDF: $e')));
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  Future<void> _copyTranscript(Recording r) async {
    final text = TextExport.transcript(r);
    if (text.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Расшифровка ещё не готова')));
      return;
    }
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Весь текст расшифровки скопирован')));
  }

  void _showShareSheet(Recording r) {
    final store = StoreScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final audioPath = store.storage.audioPath(r);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined, color: GlassPalette.amber),
                title: const Text('Поделиться PDF'),
                subtitle: const Text('Полный протокол и расшифровка по шаблону'),
                onTap: () {
                  Navigator.pop(c);
                  _sharePdf(r);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined, color: GlassPalette.indigo),
                title: const Text('Скопировать всю расшифровку'),
                subtitle: const Text('Весь текст разговора по спикерам в буфер обмена'),
                onTap: () {
                  Navigator.pop(c);
                  _copyTranscript(r);
                },
              ),
              ListTile(
                leading: const Icon(Icons.audiotrack_rounded, color: GlassPalette.teal),
                title: const Text('Поделиться аудио'),
                subtitle: Text(audioPath != null ? (r.audioFile ?? 'Аудиофайл') : 'У демо-записи нет аудиофайла'),
                onTap: () async {
                  Navigator.pop(c);
                  if (audioPath == null) {
                    messenger.showSnackBar(const SnackBar(content: Text('У этой демо-записи нет исходного аудиофайла')));
                    return;
                  }
                  await SharePlus.instance.share(ShareParams(files: [XFile(audioPath)]));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final r = store.byId(widget.id);
    if (r == null) {
      return AmbientBackdrop(
        child: Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Запись не найдена')),
        ),
      );
    }
    final title = r.displayTitle('Запись ${dayLabel(r.recordedAt)}');

    return AmbientBackdrop(
      topTint: true,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Парящая верхняя панель Craft Docs: `<` слева и «Поделиться ↑» справа прямо над акварельным фоном
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      tooltip: 'Назад',
                      onTap: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    if (_exportingPdf)
                      const Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    else
                      GlassPill(
                        onTap: () => _showShareSheet(r),
                        color: Colors.white.withValues(alpha: 0.88),
                        borderColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Поделиться',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.ios_share_rounded, size: 16, color: GlassPalette.textPrimary),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              // Единый белоснежный «бумажный» лист документа (как 4-й экран в Craft Docs)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                    boxShadow: [
                      BoxShadow(color: Color(0x141A1918), blurRadius: 28, offset: Offset(0, -4)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r.source.label}  ·  ${dayLabel(r.recordedAt)}  ·  ${durationLong(r.duration)}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: GlassPalette.textMuted),
                              ),
                              const SizedBox(height: 8),
                              InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _renameTitle(r),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GlassPalette.serif(size: 25, height: 1.18),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Padding(
                                        padding: EdgeInsets.only(top: 6),
                                        child: Icon(Icons.edit_outlined, size: 17, color: GlassPalette.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: PlayerBar(player: _player, fallbackDuration: r.duration),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: GlassPill(
                            elevated: false,
                            padding: const EdgeInsets.all(4),
                            color: GlassPalette.surfaceSubtle,
                            borderColor: Colors.transparent,
                            child: Row(
                              children: [
                                _SegmentPill(label: 'Текст', active: _tab == 0, onTap: () => setState(() => _tab = 0)),
                                _SegmentPill(label: 'Кратко', active: _tab == 1, onTap: () => setState(() => _tab = 1)),
                                _SegmentPill(label: 'Протокол', active: _tab == 2, onTap: () => setState(() => _tab = 2)),
                              ],
                            ),
                          ),
                        ),
                        if (r.status == RecordingStatus.failed && r.error != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: GlassCard(
                              radius: 16,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              color: GlassPalette.coral.withValues(alpha: 0.12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(r.error!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                                  ),
                                  TextButton(onPressed: () => store.process(r), child: const Text('Повторить')),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: IndexedStack(
                            index: _tab,
                            children: [
                              _TranscriptTab(
                                r: r,
                                onTapSpeaker: (sp) => _renameSpeaker(r, sp),
                                onTapTimecode: (sec) => _player?.seek(Duration(milliseconds: (sec * 1000).round())),
                                onCopyAll: () => _copyTranscript(r),
                              ),
                              _SummaryTab(r: r),
                              _ProtocolTab(r: r),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? Colors.white : Colors.transparent,
            boxShadow: active
                ? const [BoxShadow(color: Color(0x12111827), blurRadius: 8, offset: Offset(0, 2))]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? GlassPalette.textPrimary : GlassPalette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TranscriptTab extends StatelessWidget {
  const _TranscriptTab({
    required this.r,
    required this.onTapSpeaker,
    required this.onTapTimecode,
    required this.onCopyAll,
  });

  final Recording r;
  final void Function(int speaker) onTapSpeaker;
  final void Function(double seconds) onTapTimecode;
  final VoidCallback onCopyAll;

  @override
  Widget build(BuildContext context) {
    if (r.utterances.isEmpty) {
      return _PlaceholderState(
        icon: Icons.subtitles_outlined,
        title: r.status.label,
        subtitle: r.status == RecordingStatus.imported
            ? 'Расшифровка на телефоне будет подключена следующим этапом. Пока запись сохранена.'
            : 'Идёт обработка записи…',
      );
    }
    final blocks = r.groupedUtterances;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Нажмите на спикера, чтобы задать имя',
                style: TextStyle(fontSize: 12, color: GlassPalette.textMuted),
              ),
            ),
            const SizedBox(width: 8),
            GlassPill(
              elevated: false,
              onTap: onCopyAll,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              color: GlassPalette.surfaceSubtle,
              borderColor: Colors.transparent,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.copy_rounded, size: 14, color: GlassPalette.indigo),
                  SizedBox(width: 6),
                  Text(
                    'Скопировать всю расшифровку',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final u in blocks)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
              radius: 20,
              color: GlassPalette.bg,
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SpeakerBadge(
                        speaker: u.speaker,
                        name: r.speakerName(u.speaker),
                        onTap: () => onTapSpeaker(u.speaker),
                      ),
                      const Spacer(),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => onTapTimecode(u.start),
                        child: Text(
                          '${timecode(u.start)} – ${timecode(u.end)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: GlassPalette.textMuted,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    u.text,
                    style: const TextStyle(fontSize: 14.5, height: 1.5, color: GlassPalette.textPrimary),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Вкладка «Кратко»: акцентная карточка «Главное» с ключевыми метриками + визуальный таймлайн тем.
class _SummaryTab extends StatelessWidget {
  const _SummaryTab({required this.r});
  final Recording r;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = r.protocol;
    if (p == null) {
      return _NoProtocolState(r: r, onGenerate: () => store.regenerateProtocol(r));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        // Спокойный монохромный блок главного резюме
        GlassCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          color: GlassPalette.bg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome_outlined, size: 15, color: GlassPalette.textSecondary),
                  const SizedBox(width: 7),
                  const Expanded(
                    child: Text(
                      'ГЛАВНОЕ О ВСТРЕЧЕ',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: GlassPalette.textSecondary,
                      ),
                    ),
                  ),
                  _StatPill(icon: Icons.people_outline_rounded, text: 'Спикеров: ${p.speakersCount ?? r.speakersCount}'),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(
                p.summary.isEmpty ? '—' : p.summary,
                style: const TextStyle(
                  fontSize: 15.5,
                  height: 1.54,
                  color: GlassPalette.textPrimary,
                ),
              ),
            ],
          ),
        ),
        if (p.topics.isNotEmpty) ...[
          const SizedBox(height: 22),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'ХОД ОБСУЖДЕНИЯ ПО ТЕМАМ',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: GlassPalette.textSecondary,
              ),
            ),
          ),
          // Единая карточка-таймлайн с номерами 01, 02, 03 и синими таймкодами
          GlassCard(
            radius: 24,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
            child: Column(
              children: [
                for (var i = 0; i < p.topics.length; i++)
                  _TimelineTopicRow(
                    index: i + 1,
                    topic: p.topics[i],
                    isLast: i == p.topics.length - 1,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: GlassPalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: GlassPalette.textSecondary),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: GlassPalette.textPrimary)),
        ],
      ),
    );
  }
}

class _TimelineTopicRow extends StatelessWidget {
  const _TimelineTopicRow({required this.index, required this.topic, required this.isLast});
  final int index;
  final Topic topic;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final numLabel = index.toString().padLeft(2, '0');
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: GlassPalette.surfaceSubtle,
                  ),
                  child: Text(
                    numLabel,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: GlassPalette.textPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: GlassPalette.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          topic.title,
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                        ),
                      ),
                      if (topic.timecodes.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: GlassPalette.surfaceTint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            topic.timecodes,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: GlassPalette.textSecondary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (topic.summary.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      topic.summary,
                      style: const TextStyle(fontSize: 14, height: 1.42, color: GlassPalette.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Вкладка «Протокол»:
///   1. Договорённости и принятые решения (зелёный акцент);
///   2. Поручения и задачи с ответственным и сроком (синий акцент);
///   3. Позиции участников (кто какую позицию озвучил);
///   4. Дополнительный контекст;
///   5. Карточка записи.
class _ProtocolTab extends StatelessWidget {
  const _ProtocolTab({required this.r});
  final Recording r;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = r.protocol;
    if (p == null) {
      return _NoProtocolState(r: r, onGenerate: () => store.regenerateProtocol(r));
    }

    Widget sectionHeader(IconData icon, String title, {int? count}) => Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Row(
            children: [
              Icon(icon, size: 15, color: GlassPalette.textSecondary),
              const SizedBox(width: 7),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: GlassPalette.textSecondary,
                ),
              ),
              if (count != null && count > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: GlassPalette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                  ),
                ),
              ],
            ],
          ),
        );

    Widget numBadge(int n) => Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: GlassPalette.border),
          ),
          child: Text(
            '$n',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: GlassPalette.textPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        // 1. Договорённости и решения
        sectionHeader(Icons.handshake_outlined, 'ДОГОВОРЁННОСТИ И РЕШЕНИЯ', count: p.agreements.length),
        GlassCard(
          radius: 22,
          color: GlassPalette.bg,
          padding: const EdgeInsets.all(16),
          child: p.agreements.isEmpty
              ? const Text('Явных договорённостей не зафиксировано', style: TextStyle(color: GlassPalette.textMuted))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < p.agreements.length; i++) ...[
                      if (i > 0) const Divider(height: 22),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          numBadge(i + 1),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.agreements[i].title,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                                ),
                                if (p.agreements[i].summary.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    p.agreements[i].summary,
                                    style: const TextStyle(fontSize: 13.5, height: 1.44, color: GlassPalette.textSecondary),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 20),

        // 2. Поручения и задачи
        sectionHeader(Icons.task_alt_rounded, 'ПОРУЧЕНИЯ И ЗАДАЧИ', count: p.tasks.length),
        if (p.tasks.isEmpty)
          const GlassCard(
            radius: 22,
            color: GlassPalette.bg,
            child: Text('Конкретных поручений не зафиксировано', style: TextStyle(color: GlassPalette.textMuted)),
          )
        else
          for (var i = 0; i < p.tasks.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                radius: 22,
                color: GlassPalette.bg,
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    numBadge(i + 1),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.tasks[i].task,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                          ),
                          const SizedBox(height: 9),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _MetaTag(
                                icon: Icons.person_outline_rounded,
                                text: p.tasks[i].owner.isEmpty ? '—' : p.tasks[i].owner,
                                highlight: p.tasks[i].owner.isNotEmpty && p.tasks[i].owner != '—',
                              ),
                              _MetaTag(
                                icon: Icons.event_outlined,
                                text: p.tasks[i].deadline.isEmpty ? '—' : p.tasks[i].deadline,
                              ),
                              if (p.tasks[i].timecode.isNotEmpty && p.tasks[i].timecode != '—')
                                _MetaTag(icon: Icons.schedule_rounded, text: p.tasks[i].timecode),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

        // 3. Позиции участников
        if (p.positions.isNotEmpty) ...[
          const SizedBox(height: 12),
          sectionHeader(Icons.record_voice_over_outlined, 'ПОЗИЦИИ УЧАСТНИКОВ', count: p.positions.length),
          GlassCard(
            radius: 22,
            color: GlassPalette.bg,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < p.positions.length; i++) ...[
                  if (i > 0) const Divider(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.positions[i].participant.isEmpty ? 'Участник' : p.positions[i].participant,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: GlassPalette.textPrimary,
                          ),
                        ),
                      ),
                      if (p.positions[i].timecode.isNotEmpty && p.positions[i].timecode != '—')
                        Text(
                          p.positions[i].timecode,
                          style: const TextStyle(
                            fontSize: 12,
                            color: GlassPalette.textMuted,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    p.positions[i].position,
                    style: const TextStyle(fontSize: 14, height: 1.44, color: GlassPalette.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],

        // 4. Дополнительный контекст
        if (p.context.isNotEmpty) ...[
          const SizedBox(height: 20),
          sectionHeader(Icons.notes_rounded, 'ДОПОЛНИТЕЛЬНЫЙ КОНТЕКСТ'),
          GlassCard(
            radius: 22,
            color: GlassPalette.bg,
            padding: const EdgeInsets.all(16),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 2.5,
                    decoration: BoxDecoration(
                      color: GlassPalette.textMuted.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SelectableText(
                      p.context,
                      style: const TextStyle(fontSize: 14, height: 1.48, color: GlassPalette.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 20),
        sectionHeader(Icons.info_outline_rounded, 'КАРТОЧКА ЗАПИСИ'),
        GlassCard(
          radius: 22,
          color: GlassPalette.bg,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Дата записи: ${fullDate(r.recordedAt)}', style: const TextStyle(fontSize: 13.5)),
              const SizedBox(height: 4),
              Text('Длительность: ${durationLong(r.duration)}', style: const TextStyle(fontSize: 13.5)),
              const SizedBox(height: 4),
              Text('Источник: ${r.source.label}', style: const TextStyle(fontSize: 13.5)),
              const SizedBox(height: 4),
              Text('Спикеров: ${p.speakersCount ?? r.speakersCount}', style: const TextStyle(fontSize: 13.5)),
              if (p.qualityComment.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('Качество: ${p.qualityComment}', style: const TextStyle(fontSize: 13.5, color: GlassPalette.textSecondary)),
              ],
            ],
          ),
        ),
        if (store.settings.llmConfigured && r.utterances.isNotEmpty) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: r.status.busy ? null : () => store.regenerateProtocol(r),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Пересобрать протокол'),
          ),
        ],
      ],
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.icon, required this.text, this.highlight = false});
  final IconData icon;
  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: GlassPalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: highlight ? GlassPalette.textPrimary : GlassPalette.textMuted),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.w500,
              color: highlight ? GlassPalette.textPrimary : GlassPalette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoProtocolState extends StatelessWidget {
  const _NoProtocolState({required this.r, required this.onGenerate});
  final Recording r;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    if (r.status == RecordingStatus.summarizing) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Готовлю протокол…')],
        ),
      );
    }
    if (r.utterances.isEmpty) {
      return const _PlaceholderState(
        icon: Icons.description_outlined,
        title: 'Нет расшифровки',
        subtitle: 'Протокол появится автоматически после расшифровки записи.',
      );
    }
    if (!store.settings.llmConfigured) {
      return const _PlaceholderState(
        icon: Icons.tune_outlined,
        title: 'ИИ не подключён',
        subtitle: 'Укажите адрес сервера ИИ в Настройках, чтобы автоматически собирать протоколы.',
      );
    }
    return Center(
      child: FilledButton.icon(
        onPressed: onGenerate,
        icon: const Icon(Icons.auto_awesome_rounded),
        label: const Text('Сделать протокол'),
      ),
    );
  }
}

class _PlaceholderState extends StatelessWidget {
  const _PlaceholderState({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: GlassCard(
          radius: 24,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: GlassPalette.textSecondary),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, height: 1.4, color: GlassPalette.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
