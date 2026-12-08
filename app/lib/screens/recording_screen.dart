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
import 'player_bar.dart';

/// Экран записи: плеер и три вкладки — Текст · Кратко · Протокол.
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
    // just_audio не воспроизводит сырой .ops напрямую — пока играем .wav (после декодирования .ops → .wav).
    if (path == null || !path.toLowerCase().endsWith('.wav') || path == _loadedAudioPath) return;
    _loadedAudioPath = path;
    final p = _player ??= AudioPlayer();
    try {
      await p.setFilePath(path);
      if (mounted) setState(() {});
    } catch (_) {
      // Если файл не удалось открыть плеером, просто скрываем плеер.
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
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Поделиться PDF'),
              subtitle: const Text('Полный протокол и расшифровка по шаблону'),
              onTap: () {
                Navigator.pop(c);
                _sharePdf(r);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Копировать протокол'),
              onTap: () {
                Navigator.pop(c);
                _copyText(TextExport.protocol(r), 'Протокол');
              },
            ),
            ListTile(
              leading: const Icon(Icons.notes_outlined),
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
            const SizedBox(height: 8),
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
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Запись не найдена')),
      );
    }
    final title = r.protocol?.title.isNotEmpty == true ? r.protocol!.title : 'Запись ${dayLabel(r.recordedAt)}';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                '${dayLabel(r.recordedAt)} · ${durationLabel(r.duration)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
          actions: [
            if (_exportingPdf)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else
              IconButton(
                tooltip: 'Копировать / Поделиться',
                icon: const Icon(Icons.ios_share),
                onPressed: () => _showShareSheet(r),
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Текст'),
              Tab(text: 'Кратко'),
              Tab(text: 'Протокол'),
            ],
          ),
        ),
        body: Column(
          children: [
            if (_player != null) ...[
              PlayerBar(player: _player!),
              const Divider(height: 1),
            ],
            if (r.status == RecordingStatus.failed && r.error != null)
              MaterialBanner(
                content: Text(r.error!, maxLines: 3, overflow: TextOverflow.ellipsis),
                actions: [
                  TextButton(onPressed: () => store.process(r), child: const Text('Повторить')),
                ],
              ),
            Expanded(
              child: TabBarView(
                children: [
                  _TranscriptTab(
                    r: r,
                    onTapSpeaker: (sp) => _renameSpeaker(r, sp),
                    onTapTimecode: (sec) => _player?.seek(Duration(milliseconds: (sec * 1000).round())),
                  ),
                  _SummaryTab(r: r),
                  _ProtocolTab(r: r),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TranscriptTab extends StatelessWidget {
  const _TranscriptTab({required this.r, required this.onTapSpeaker, required this.onTapTimecode});
  final Recording r;
  final void Function(int speaker) onTapSpeaker;
  final void Function(double seconds) onTapTimecode;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    if (r.utterances.isEmpty) {
      return _PlaceholderState(
        icon: Icons.subtitles_outlined,
        title: r.status.label,
        subtitle: r.status == RecordingStatus.imported
            ? 'Расшифровка на телефоне будет подключена следующим этапом. Пока запись сохранена.'
            : 'Идёт обработка записи…',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      itemCount: r.utterances.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, i) {
        final u = r.utterances[i];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => onTapSpeaker(u.speaker),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      r.speakerName(u.speaker),
                      style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => onTapTimecode(u.start),
                  child: Text(
                    timecode(u.start),
                    style: t.textTheme.labelMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SelectableText(u.text, style: t.textTheme.bodyLarge),
          ],
        );
      },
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
    final t = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        SelectableText(p.summary.isEmpty ? '—' : p.summary, style: t.textTheme.bodyLarge?.copyWith(height: 1.45)),
        if (p.topics.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Темы обсуждения', style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final topic in p.topics)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(topic.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                      if (topic.timecodes.isNotEmpty)
                        Text(topic.timecodes, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                  if (topic.summary.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(topic.summary, style: t.textTheme.bodyMedium),
                  ],
                ],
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
    final t = Theme.of(context);
    Widget section(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.textTheme.titleMedium),
              const SizedBox(height: 8),
              child,
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        section(
          'Договорённости и решения',
          p.agreements.isEmpty
              ? Text('—', style: t.textTheme.bodyMedium)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final a in p.agreements)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            if (a.summary.isNotEmpty) Text(a.summary, style: t.textTheme.bodyMedium),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        section(
          'Задачи',
          p.tasks.isEmpty
              ? Text('—', style: t.textTheme.bodyMedium)
              : Column(
                  children: [
                    for (final task in p.tasks)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(task.task, style: const TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                children: [
                                  Text('Ответственный: ${task.owner.isEmpty ? '—' : task.owner}',
                                      style: t.textTheme.bodySmall),
                                  Text('Срок: ${task.deadline.isEmpty ? '—' : task.deadline}',
                                      style: t.textTheme.bodySmall),
                                  if (task.timecode.isNotEmpty && task.timecode != '—')
                                    Text(task.timecode,
                                        style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        if (p.context.isNotEmpty) section('Контекст', SelectableText(p.context, style: t.textTheme.bodyMedium)),
        section(
          'Карточка записи',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Дата записи: ${fullDate(r.recordedAt)}'),
              Text('Длительность: ${timecode(r.duration)}'),
              Text('Спикеров: ${p.speakersCount ?? r.speakersCount}'),
              if (p.qualityComment.isNotEmpty) Text('Качество: ${p.qualityComment}'),
            ],
          ),
        ),
        if (store.settings.llmConfigured && r.utterances.isNotEmpty)
          OutlinedButton.icon(
            onPressed: r.status.busy ? null : () => store.regenerateProtocol(r),
            icon: const Icon(Icons.refresh),
            label: const Text('Пересобрать протокол'),
          ),
      ],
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
        icon: const Icon(Icons.auto_awesome),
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
    final t = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: t.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(title, style: t.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
