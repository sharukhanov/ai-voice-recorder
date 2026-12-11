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

/// Экран записи в стиле Liquid Glass: плеер, пилюльный переключатель Текст · Кратко · Протокол,
/// цветные бейджи спикеров и экспорт в PDF.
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

  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label скопирован')));
  }

  void _showShareSheet(Recording r) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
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
              title: const Text('Копировать протокол'),
              onTap: () {
                Navigator.pop(c);
                _copyText(TextExport.protocol(r), 'Протокол');
              },
            ),
            ListTile(
              leading: const Icon(Icons.notes_outlined, color: GlassPalette.teal),
              title: const Text('Копировать расшифровку'),
              onTap: () {
                Navigator.pop(c);
                _copyText(TextExport.transcript(r), 'Текст');
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Отправить текстом'),
              onTap: () {
                Navigator.pop(c);
                SharePlus.instance.share(ShareParams(text: TextExport.protocol(r)));
              },
            ),
            const SizedBox(height: 12),
          ],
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
    final title = r.protocol?.title.isNotEmpty == true ? r.protocol!.title : 'Запись ${dayLabel(r.recordedAt)}';

    return AmbientBackdrop(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Верхняя стеклянная шапка
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      tooltip: 'Назад',
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${dayLabel(r.recordedAt)} · ${durationLabel(r.duration)}',
                            style: const TextStyle(fontSize: 12, color: GlassPalette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_exportingPdf)
                      const Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    else
                      GlassIconButton(
                        icon: Icons.ios_share_rounded,
                        tooltip: 'Копировать / PDF',
                        onTap: () => _showShareSheet(r),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: PlayerBar(player: _player, fallbackDuration: r.duration),
              ),
              const SizedBox(height: 12),
              // Стеклянный сегментный переключатель
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GlassPill(
                  elevated: false,
                  padding: const EdgeInsets.all(4),
                  color: GlassPalette.surfaceTint,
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
                    color: GlassPalette.coral.withValues(alpha: 0.16),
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
                      onCopyAll: () => _copyText(TextExport.transcript(r), 'Текст'),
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        Row(
          children: [
            const Text(
              'Нажмите на спикера, чтобы задать имя',
              style: TextStyle(fontSize: 12, color: GlassPalette.textMuted),
            ),
            const Spacer(),
            GlassPill(
              elevated: false,
              onTap: onCopyAll,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              color: Colors.white,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.copy_rounded, size: 13, color: GlassPalette.textSecondary),
                  SizedBox(width: 5),
                  Text('Копировать', style: TextStyle(fontSize: 12, color: GlassPalette.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final u in r.utterances)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
              radius: 20,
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
                          timecode(u.start),
                          style: const TextStyle(
                            fontSize: 12,
                            color: GlassPalette.textMuted,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    u.text,
                    style: const TextStyle(fontSize: 15, height: 1.45, color: GlassPalette.textPrimary),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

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
        GlassCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'РЕЗЮМЕ',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.0, color: GlassPalette.textSecondary),
              ),
              const SizedBox(height: 10),
              SelectableText(
                p.summary.isEmpty ? '—' : p.summary,
                style: const TextStyle(fontSize: 15, height: 1.5, color: GlassPalette.textPrimary),
              ),
            ],
          ),
        ),
        if (p.topics.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'ТЕМЫ ОБСУЖДЕНИЯ',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.0, color: GlassPalette.textSecondary),
            ),
          ),
          for (final topic in p.topics)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                radius: 20,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(topic.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        ),
                        if (topic.timecodes.isNotEmpty)
                          Text(
                            topic.timecodes,
                            style: const TextStyle(
                              fontSize: 12,
                              color: GlassPalette.textMuted,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                      ],
                    ),
                    if (topic.summary.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(topic.summary, style: const TextStyle(fontSize: 13.5, height: 1.4, color: GlassPalette.textSecondary)),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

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

    Widget label(String t) => Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            t,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.0, color: GlassPalette.textSecondary),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        label('ЗАДАЧИ'),
        if (p.tasks.isEmpty)
          const GlassCard(radius: 18, child: Text('—', style: TextStyle(color: GlassPalette.textSecondary)))
        else
          for (final task in p.tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                radius: 20,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task.task, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _MetaTag(icon: Icons.person_outline_rounded, text: task.owner.isEmpty ? '—' : task.owner),
                        _MetaTag(icon: Icons.event_outlined, text: task.deadline.isEmpty ? '—' : task.deadline),
                        if (task.timecode.isNotEmpty && task.timecode != '—')
                          _MetaTag(icon: Icons.schedule_rounded, text: task.timecode),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 16),
        label('ДОГОВОРЁННОСТИ И РЕШЕНИЯ'),
        GlassCard(
          radius: 20,
          padding: const EdgeInsets.all(16),
          child: p.agreements.isEmpty
              ? const Text('—', style: TextStyle(color: GlassPalette.textSecondary))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < p.agreements.length; i++) ...[
                      if (i > 0) const Divider(height: 20),
                      Text(p.agreements[i].title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                      if (p.agreements[i].summary.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(p.agreements[i].summary,
                            style: const TextStyle(fontSize: 13.5, height: 1.4, color: GlassPalette.textSecondary)),
                      ],
                    ],
                  ],
                ),
        ),
        if (p.context.isNotEmpty) ...[
          const SizedBox(height: 16),
          label('КОНТЕКСТ'),
          GlassCard(
            radius: 20,
            padding: const EdgeInsets.all(16),
            child: SelectableText(p.context, style: const TextStyle(fontSize: 14, height: 1.45, color: GlassPalette.textSecondary)),
          ),
        ],
        const SizedBox(height: 16),
        label('КАРТОЧКА ЗАПИСИ'),
        GlassCard(
          radius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Дата записи: ${fullDate(r.recordedAt)}', style: const TextStyle(fontSize: 13.5)),
              const SizedBox(height: 4),
              Text('Длительность: ${timecode(r.duration)}', style: const TextStyle(fontSize: 13.5)),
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
  const _MetaTag({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: GlassPalette.surfaceTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: GlassPalette.textSecondary),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12, color: GlassPalette.textSecondary)),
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
        subtitle: 'Укажите адрес сервера Qwen в Настройках, чтобы автоматически собирать протоколы.',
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
