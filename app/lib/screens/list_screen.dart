import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../format.dart';
import '../main.dart';
import '../models.dart';
import '../services/pdf_export.dart';
import '../services/text_export.dart';
import '../theme.dart';
import 'recording_screen.dart';

/// Главный экран в лёгком светлом стиле: статус Bluetooth AIREC, поиск и воздушные карточки записей.
class ListScreen extends StatefulWidget {
  const ListScreen({super.key, required this.onOpenDevice});
  final VoidCallback onOpenDevice;

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  bool _searching = false;
  String _query = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<bool> _confirmDelete(Recording r) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Удалить запись?'),
          content: const Text('Запись, расшифровка и протокол удалятся с телефона. На диктофоне файл останется.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Удалить', style: TextStyle(color: GlassPalette.coral)),
            ),
          ],
        ),
      ) ??
      false;

  List<Recording> _filter(List<Recording> all) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((r) {
      final inTitle = (r.protocol?.title ?? '').toLowerCase().contains(q);
      final inSummary = (r.protocol?.summary ?? '').toLowerCase().contains(q);
      final inText = r.utterances.any((u) => u.text.toLowerCase().contains(q));
      return inTitle || inSummary || inText;
    }).toList();
  }

  void _open(Recording r) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => RecordingScreen(id: r.id)));
  }

  /// «2 записи · 8 мин» — короткая сводка под заголовком.
  String _librarySummary(List<Recording> all) {
    if (all.isEmpty) return 'Пока ничего нет';
    final n = all.length;
    final word = (n % 10 == 1 && n % 100 != 11)
        ? 'запись'
        : (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 10 || n % 100 >= 20))
            ? 'записи'
            : 'записей';
    final total = all.fold<double>(0, (s, r) => s + r.duration);
    return '$n $word · ${durationLabel(total)}';
  }

  void _showShareMenu(Recording r) {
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
                leading: const Icon(Icons.audiotrack_rounded, color: GlassPalette.indigo),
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
              ListTile(
                leading: const Icon(Icons.notes_rounded, color: GlassPalette.teal),
                title: const Text('Поделиться транскрибацией'),
                subtitle: const Text('Полный текст расшифровки по спикерам'),
                onTap: () async {
                  Navigator.pop(c);
                  final text = TextExport.transcript(r);
                  if (text.isEmpty) {
                    messenger.showSnackBar(const SnackBar(content: Text('Расшифровка ещё не готова')));
                    return;
                  }
                  try {
                    await SharePlus.instance.share(ShareParams(text: text));
                  } catch (_) {
                    await Clipboard.setData(ClipboardData(text: text));
                    messenger.showSnackBar(const SnackBar(content: Text('Транскрибация скопирована в буфер')));
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined, color: GlassPalette.amber),
                title: const Text('Поделиться протоколом (PDF)'),
                subtitle: const Text('Резюме, задачи, договорённости и текст'),
                onTap: () async {
                  Navigator.pop(c);
                  try {
                    final bytes = Uint8List.fromList(await PdfExport.build(r));
                    await Printing.sharePdf(bytes: bytes, filename: PdfExport.fileName(r));
                  } catch (e) {
                    messenger.showSnackBar(SnackBar(content: Text('Не удалось сформировать PDF: $e')));
                  }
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
    final items = _filter(store.recordings);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Записи',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.9,
                            color: GlassPalette.textPrimary,
                          ),
                        ),
                      ),
                      GlassIconButton(
                        tooltip: 'Поиск',
                        icon: _searching ? Icons.close_rounded : Icons.search_rounded,
                        onTap: () => setState(() {
                          _searching = !_searching;
                          if (!_searching) {
                            _searchCtrl.clear();
                            _query = '';
                          }
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _librarySummary(store.recordings),
                          style: const TextStyle(fontSize: 13.5, color: GlassPalette.textSecondary),
                        ),
                      ),
                      _DeviceStatusPill(connected: false, onTap: widget.onOpenDevice),
                    ],
                  ),
                  if (_searching) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        hintText: 'Поиск по названиям, резюме и тексту…',
                        prefixIcon: Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(searching: _searching),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 116),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, i) {
                  final r = items[i];
                  return FadeSlideIn(
                    delay: Duration(milliseconds: (i * 70).clamp(0, 280)),
                    child: Dismissible(
                      key: ValueKey(r.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        decoration: BoxDecoration(
                          color: GlassPalette.coral.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(26),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(Icons.delete_outline_rounded, color: GlassPalette.coral),
                      ),
                      confirmDismiss: (_) => _confirmDelete(r),
                      onDismissed: (_) => store.delete(r),
                      child: _UnifiedRecordingCard(
                        r: r,
                        onTap: () => _open(r),
                        onShare: () => _showShareMenu(r),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Воздушная белая карточка записи:
///   1. источник слева и «Поделиться» в правом верхнем углу;
///   2. заголовок встречи;
///   3. краткое саммари;
///   4. тонкий разделитель и дата/длительность с иконками.
class _UnifiedRecordingCard extends StatelessWidget {
  const _UnifiedRecordingCard({
    required this.r,
    required this.onTap,
    required this.onShare,
  });

  final Recording r;
  final VoidCallback onTap;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final title = r.protocol?.title.isNotEmpty == true ? r.protocol!.title : 'Запись ${dayLabel(r.recordedAt)}';
    final summary = r.status == RecordingStatus.ready ? r.cardSummary : r.status.label;

    return GlassCard(
      onTap: onTap,
      radius: 26,
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _SourceChip(source: r.source),
              const Spacer(),
              if (r.status.busy)
                const SizedBox(
                  width: 36,
                  height: 36,
                  child: Center(
                    child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                )
              else
                _ShareButton(onTap: onShare),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.25,
              letterSpacing: -0.3,
              color: GlassPalette.textPrimary,
            ),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                height: 1.44,
                color: r.status == RecordingStatus.failed ? GlassPalette.coral : GlassPalette.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(height: 1, color: GlassPalette.borderSoft),
          const SizedBox(height: 11),
          Row(
            children: [
              _MetaItem(icon: Icons.event_outlined, text: dayLabel(r.recordedAt), tooltip: 'Когда записано'),
              const SizedBox(width: 18),
              _MetaItem(icon: Icons.timer_outlined, text: durationLong(r.duration), tooltip: 'Длительность записи'),
            ],
          ),
        ],
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.source});
  final RecordingSource source;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (source) {
      RecordingSource.airec => (Icons.graphic_eq_rounded, GlassPalette.indigo),
      RecordingSource.phone => (Icons.mic_none_rounded, GlassPalette.coral),
      RecordingSource.files => (Icons.audio_file_outlined, GlassPalette.amber),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 5, 11, 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withValues(alpha: 0.1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            source.label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Поделиться аудио или текстом',
      child: Material(
        color: GlassPalette.surfaceTint,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox(
            width: 36,
            height: 36,
            child: Icon(Icons.ios_share_rounded, size: 17, color: GlassPalette.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text, required this.tooltip});
  final IconData icon;
  final String text;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: GlassPalette.textMuted),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: GlassPalette.textSecondary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceStatusPill extends StatelessWidget {
  const _DeviceStatusPill({required this.connected, required this.onTap});
  final bool connected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = connected ? GlassPalette.emerald : GlassPalette.textMuted;
    return GlassPill(
      elevated: false,
      onTap: onTap,
      color: Colors.white.withValues(alpha: 0.85),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 7),
          Text(
            connected ? 'AIREC подключён' : 'AIREC не подключён',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: GlassPalette.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.searching});
  final bool searching;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 96),
        child: GlassCard(
          radius: 26,
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                searching ? Icons.search_off_rounded : Icons.graphic_eq_rounded,
                size: 44,
                color: GlassPalette.indigo,
              ),
              const SizedBox(height: 14),
              Text(
                searching ? 'Ничего не нашлось' : 'Записей пока нет',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                searching
                    ? 'Попробуйте другое слово из названия или расшифровки.'
                    : 'Нажмите «+», чтобы записать с телефона, забрать записи с AIREC по Bluetooth или загрузить аудиофайл.',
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
