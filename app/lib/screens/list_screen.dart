import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../main.dart';
import '../models.dart';
import '../store.dart';
import 'recording_screen.dart';
import 'settings_screen.dart';

/// Главный экран: один список записей.
class ListScreen extends StatefulWidget {
  const ListScreen({super.key});

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  bool _importing = false;

  Future<void> _import() async {
    final store = StoreScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Записи с диктофона (папка RECORD)',
      type: FileType.any,
    );
    if (picked.isEmpty) return;
    setState(() => _importing = true);
    try {
      final files = <ImportFile>[];
      for (final f in picked) {
        files.add(ImportFile(f.name, await f.length() ?? 0, f.readAsBytes));
      }
      final res = await store.importFiles(files);
      messenger.showSnackBar(SnackBar(content: Text(res.message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Не удалось добавить записи: $e')));
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<bool> _confirmDelete(Recording r) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Удалить запись?'),
          content: const Text('Запись, расшифровка и протокол удалятся с телефона. На диктофоне файл останется.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Удалить')),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final items = store.recordings;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Записи'),
        actions: [
          IconButton(
            tooltip: 'Настройки',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: items.isEmpty
          ? const _EmptyState()
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 20),
              itemBuilder: (context, i) {
                final r = items[i];
                return Dismissible(
                  key: ValueKey(r.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Theme.of(context).colorScheme.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    child: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.onError),
                  ),
                  confirmDismiss: (_) => _confirmDelete(r),
                  onDismissed: (_) => store.delete(r),
                  child: _RecordingTile(r),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importing ? null : _import,
        icon: _importing
            ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.add),
        label: const Text('Добавить записи'),
      ),
    );
  }
}

class _RecordingTile extends StatelessWidget {
  const _RecordingTile(this.r);
  final Recording r;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final title = r.protocol?.title.isNotEmpty == true ? r.protocol!.title : 'Запись ${dayLabel(r.recordedAt)}';
    final second = r.status == RecordingStatus.ready ? r.preview : r.status.label;
    return ListTile(
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text('${dayLabel(r.recordedAt)} · ${durationLabel(r.duration)}'),
          if (second.isNotEmpty)
            Text(
              second,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: r.status == RecordingStatus.failed ? t.colorScheme.error : t.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      trailing: r.status.busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : null,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordingScreen(id: r.id))),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mic_none, size: 56, color: t.colorScheme.primary),
            const SizedBox(height: 16),
            Text('Записей пока нет', style: t.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Подключите диктофон кабелем USB‑C, нажмите «Добавить записи» и выберите файлы '
              'в папке RECORD на диске диктофона.',
              textAlign: TextAlign.center,
              style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
