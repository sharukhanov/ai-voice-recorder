import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';
import 'recording_screen.dart';

/// Главный экран: статус диктофона, поиск, hero-карточка последней записи и список остальных.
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

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final items = _filter(store.recordings);
    final showHero = !_searching && items.isNotEmpty;
    final hero = showHero ? items.first : null;
    final rest = showHero ? items.skip(1).toList() : items;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Записи',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -0.6,
                            color: GlassPalette.textPrimary,
                          ),
                        ),
                      ),
                      GlassPill(
                        onTap: widget.onOpenDevice,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: GlassPalette.amber,
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              'AIREC · USB‑C',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: GlassPalette.textPrimary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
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
                  if (_searching) ...[
                    const SizedBox(height: 12),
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
          else ...[
            if (hero != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                  child: _HeroRecordingCard(r: hero, onTap: () => _open(hero)),
                ),
              ),
            if (rest.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 2, 20, 10),
                  child: Text(
                    _searching ? 'Найдено: ${rest.length}' : 'Ранее',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: GlassPalette.textSecondary,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 116),
              sliver: SliverList.separated(
                itemCount: rest.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final r = rest[i];
                  return Dismissible(
                    key: ValueKey(r.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      decoration: BoxDecoration(
                        color: GlassPalette.coral.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: GlassPalette.coral.withValues(alpha: 0.5)),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      child: const Icon(Icons.delete_outline_rounded, color: GlassPalette.coral),
                    ),
                    confirmDismiss: (_) => _confirmDelete(r),
                    onDismissed: (_) => store.delete(r),
                    child: _RecordingCard(r: r, onTap: () => _open(r)),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Hero-карточка последней записи в духе Smart Ring: градиент индиго→янтарь, волна и пилюля Play.
class _HeroRecordingCard extends StatelessWidget {
  const _HeroRecordingCard({required this.r, required this.onTap});
  final Recording r;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = r.protocol?.title.isNotEmpty == true ? r.protocol!.title : 'Запись ${dayLabel(r.recordedAt)}';
    final tasksCount = r.protocol?.tasks.length ?? 0;

    return GlassCard(
      onTap: onTap,
      radius: 28,
      padding: const EdgeInsets.all(20),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          GlassPalette.indigo.withValues(alpha: 0.34),
          const Color(0xFF28243D).withValues(alpha: 0.55),
          GlassPalette.amber.withValues(alpha: 0.28),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'ПОСЛЕДНЯЯ ЗАПИСЬ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                  color: GlassPalette.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                dayLabel(r.recordedAt),
                style: const TextStyle(fontSize: 12, color: GlassPalette.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w500,
              height: 1.2,
              color: GlassPalette.textPrimary,
            ),
          ),
          if (r.preview.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              r.preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, height: 1.35, color: GlassPalette.textSecondary),
            ),
          ],
          const SizedBox(height: 18),
          WaveformView(seed: r.id.hashCode, bars: 36, height: 34, progress: 0.38),
          const SizedBox(height: 16),
          Row(
            children: [
              GlassPill(
                color: const Color(0x30FFFFFF),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.play_arrow_rounded, size: 18, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      timecode(r.duration),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (r.speakersCount > 0)
                GlassPill(
                  color: const Color(0x18FFFFFF),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: Text(
                    'Спикеров: ${r.speakersCount}',
                    style: const TextStyle(fontSize: 12, color: GlassPalette.textSecondary),
                  ),
                ),
              if (tasksCount > 0) ...[
                const SizedBox(width: 8),
                GlassPill(
                  color: const Color(0x18FFFFFF),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: Text(
                    'Задач: $tasksCount',
                    style: const TextStyle(fontSize: 12, color: GlassPalette.textSecondary),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _RecordingCard extends StatelessWidget {
  const _RecordingCard({required this.r, required this.onTap});
  final Recording r;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = r.protocol?.title.isNotEmpty == true ? r.protocol!.title : 'Запись ${dayLabel(r.recordedAt)}';
    final subtitle = r.status == RecordingStatus.ready ? r.preview : r.status.label;

    return GlassCard(
      onTap: onTap,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dayLabel(r.recordedAt)} · ${durationLabel(r.duration)}',
                  style: const TextStyle(fontSize: 12.5, color: GlassPalette.textSecondary),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: r.status == RecordingStatus.failed ? GlassPalette.coral : GlassPalette.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (r.status.busy)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            GlassPill(
              padding: const EdgeInsets.all(9),
              color: const Color(0x1FFFFFFF),
              child: const Icon(Icons.play_arrow_rounded, size: 18, color: GlassPalette.textPrimary),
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
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text(
                searching
                    ? 'Попробуйте другое слово из названия или расшифровки.'
                    : 'Подключите диктофон AIREC по USB‑C и нажмите «+», чтобы выбрать файлы из папки RECORD.',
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
