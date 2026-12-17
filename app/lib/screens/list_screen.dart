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

/// Главный экран в стиле Atoms:
/// - тёплая бумажная база `#F5F4EF`, статус AIREC слева и чёрная пилюля «+ Запись» справа;
/// - компактная лента дней недели (нажатие фильтрует по дню, повторное — показывает все);
/// - постоянно открытая мягкая строка поиска;
/// - крупные супер-скруглённые белые карточки (`30px`) с редакционной антиквой `Georgia`
///   и кнопкой «Поделиться ↑» в правом верхнем углу.
class ListScreen extends StatefulWidget {
  const ListScreen({
    super.key,
    required this.onOpenDevice,
    required this.onAddRecording,
    this.importing = false,
  });

  final VoidCallback onOpenDevice;
  final VoidCallback onAddRecording;
  final bool importing;

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  String _query = '';
  DateTime? _selectedDay;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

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
    return all.where((r) {
      if (_selectedDay != null && !_sameDay(r.recordedAt, _selectedDay!)) return false;
      if (q.isEmpty) return true;
      final inTitle = (r.protocol?.title ?? '').toLowerCase().contains(q);
      final inSummary = (r.protocol?.summary ?? '').toLowerCase().contains(q);
      final inText = r.utterances.any((u) => u.text.toLowerCase().contains(q));
      return inTitle || inSummary || inText;
    }).toList();
  }

  void _open(Recording r) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => RecordingScreen(id: r.id)));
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
                leading: const Icon(Icons.picture_as_pdf_outlined, color: GlassPalette.warmOrange),
                title: const Text('Поделиться PDF'),
                subtitle: const Text('Полный протокол и расшифровка по шаблону'),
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
              ListTile(
                leading: const Icon(Icons.copy_outlined, color: GlassPalette.indigo),
                title: const Text('Скопировать всю расшифровку'),
                subtitle: const Text('Весь текст разговора по спикерам в буфер обмена'),
                onTap: () async {
                  Navigator.pop(c);
                  final text = TextExport.transcript(r);
                  if (text.isEmpty) {
                    messenger.showSnackBar(const SnackBar(content: Text('Расшифровка ещё не готова')));
                    return;
                  }
                  await Clipboard.setData(ClipboardData(text: text));
                  messenger.showSnackBar(const SnackBar(content: Text('Весь текст расшифровки скопирован')));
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
    final all = store.recordings;
    final items = _filter(all);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Верхняя панель в стиле Atoms: статус AIREC слева + чёрная пилюля «+ Запись» справа
                  Row(
                    children: [
                      _DeviceStatusPill(connected: false, onTap: widget.onOpenDevice),
                      const Spacer(),
                      Material(
                        color: GlassPalette.inkButton,
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: widget.importing ? null : widget.onAddRecording,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.importing)
                                  const SizedBox.square(
                                    dimension: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                else
                                  const Icon(Icons.add_rounded, size: 17, color: Colors.white),
                                const SizedBox(width: 5),
                                const Text(
                                  'Запись',
                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Интерактивная лента дней недели (как в Atoms)
                  _WeekStrip(
                    recordings: all,
                    selectedDay: _selectedDay,
                    onSelectDay: (d) => setState(() {
                      _selectedDay = (_selectedDay != null && _sameDay(_selectedDay!, d)) ? null : d;
                    }),
                  ),
                  const SizedBox(height: 16),
                  // Постоянно открытая строка поиска
                  GlassCard(
                    radius: 999,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, size: 19, color: GlassPalette.textMuted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _query = v),
                            style: const TextStyle(fontSize: 14.5, color: GlassPalette.textPrimary),
                            decoration: const InputDecoration(
                              hintText: 'Поиск по встречам и тексту…',
                              hintStyle: TextStyle(fontSize: 14, color: GlassPalette.textMuted),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 11),
                            ),
                          ),
                        ),
                        if (_query.isNotEmpty)
                          GestureDetector(
                            onTap: () => setState(() {
                              _searchCtrl.clear();
                              _query = '';
                            }),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: GlassPalette.surfaceTint,
                              ),
                              child: const Icon(Icons.close_rounded, size: 14, color: GlassPalette.textSecondary),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(
                filtered: _query.trim().isNotEmpty || _selectedDay != null,
                onReset: () => setState(() {
                  _selectedDay = null;
                  _query = '';
                  _searchCtrl.clear();
                }),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 110),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, i) {
                  final r = items[i];
                  return FadeSlideIn(
                    delay: Duration(milliseconds: (i * 55).clamp(0, 220)),
                    child: Dismissible(
                      key: ValueKey(r.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        decoration: BoxDecoration(
                          color: GlassPalette.coral.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 26),
                        child: const Icon(Icons.delete_outline_rounded, color: GlassPalette.coral),
                      ),
                      confirmDismiss: (_) => _confirmDelete(r),
                      onDismissed: (_) => store.delete(r),
                      child: _AtomsRecordingCard(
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

/// Лента последних 7 дней (как в Atoms: дни недели, сегодня в чёрной пилюле, оранжевая точка — есть записи).
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.recordings,
    required this.selectedDay,
    required this.onSelectDay,
  });

  final List<Recording> recordings;
  final DateTime? selectedDay;
  final void Function(DateTime day) onSelectDay;

  static const _weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final d in days)
          _DayCell(
            label: _sameDay(d, today) ? 'Сег' : _weekdays[d.weekday - 1],
            number: two(d.day),
            isToday: _sameDay(d, today),
            isSelected: selectedDay != null && _sameDay(d, selectedDay!),
            hasRecordings: recordings.any((r) => _sameDay(r.recordedAt, d)),
            onTap: () => onSelectDay(d),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.label,
    required this.number,
    required this.isToday,
    required this.isSelected,
    required this.hasRecordings,
    required this.onTap,
  });

  final String label;
  final String number;
  final bool isToday;
  final bool isSelected;
  final bool hasRecordings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final highlight = isSelected || isToday;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 44,
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                color: highlight ? GlassPalette.textPrimary : GlassPalette.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 32,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: isSelected
                    ? GlassPalette.warmOrange
                    : isToday
                        ? GlassPalette.inkButton
                        : Colors.transparent,
              ),
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                  color: highlight ? Colors.white : GlassPalette.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 5),
            Container(
              width: 4.5,
              height: 4.5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasRecordings ? GlassPalette.warmOrange : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Мягкая «подушечная» карточка записи (Atoms): `radius: 30`, editorial Serif-заголовок,
/// пилюля «Поделиться ↑» в правом углу, источник, краткое саммари, дата и длительность.
class _AtomsRecordingCard extends StatelessWidget {
  const _AtomsRecordingCard({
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
      radius: 30,
      padding: const EdgeInsets.fromLTRB(22, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SourceTag(source: r.source),
              const Spacer(),
              if (r.status.busy)
                const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              else
                Material(
                  color: GlassPalette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: onShare,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Поделиться',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: GlassPalette.textPrimary),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.ios_share_rounded, size: 13.5, color: GlassPalette.textPrimary),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GlassPalette.serif(size: 22, height: 1.22),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                height: 1.46,
                color: r.status == RecordingStatus.failed ? GlassPalette.coral : GlassPalette.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 16),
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

class _SourceTag extends StatelessWidget {
  const _SourceTag({required this.source});
  final RecordingSource source;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (source) {
      RecordingSource.airec => (Icons.graphic_eq_rounded, GlassPalette.warmOrange),
      RecordingSource.phone => (Icons.mic_none_rounded, GlassPalette.indigo),
      RecordingSource.files => (Icons.audio_file_outlined, GlassPalette.teal),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(
          source.label,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: GlassPalette.textSecondary),
        ),
      ],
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
          Icon(icon, size: 14.5, color: GlassPalette.textMuted),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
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
      color: Colors.white,
      borderColor: GlassPalette.border,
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
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: GlassPalette.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtered, required this.onReset});
  final bool filtered;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 96),
        child: GlassCard(
          radius: 30,
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                filtered ? 'В этот день записей нет' : 'Записей пока нет',
                style: GlassPalette.serif(size: 21),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                filtered
                    ? 'Сбросьте фильтр, чтобы увидеть все встречи.'
                    : 'Нажмите «+ Запись» сверху, чтобы записать с телефона, забрать записи с AIREC или загрузить файл.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, height: 1.45, color: GlassPalette.textSecondary),
              ),
              if (filtered) ...[
                const SizedBox(height: 14),
                TextButton(onPressed: onReset, child: const Text('Показать все записи')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
