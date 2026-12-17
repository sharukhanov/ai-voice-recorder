import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'list_screen.dart';
import 'settings_screen.dart';

/// Каркас приложения в духе Atoms + Craft: центрированный парящий нижний док
/// с компактными вертикальными иконками (Записи · Настройки), а кнопка «+ Запись»
/// вынесена в правый верхний угол главного экрана (как «+ Habits» в Atoms).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _tab = widget.initialTab.clamp(0, 1);
  bool _importing = false;

  Future<void> _importFiles({required RecordingSource source, required String title}) async {
    if (_importing) return;
    final store = StoreScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.pickFiles(
      dialogTitle: title,
      type: FileType.any,
    );
    if (picked.isEmpty) return;
    setState(() => _importing = true);
    try {
      final files = <ImportFile>[];
      for (final f in picked) {
        files.add(ImportFile(f.name, await f.length() ?? 0, f.readAsBytes));
      }
      final res = await store.importFiles(files, source: source);
      messenger.showSnackBar(SnackBar(content: Text(res.message)));
      if (mounted && res.added > 0) setState(() => _tab = 0);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Не удалось добавить записи: $e')));
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _showAddMenu() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 14),
                child: Text('Новая запись', style: GlassPalette.serif(size: 22)),
              ),
              _AddOptionTile(
                icon: Icons.mic_rounded,
                accent: GlassPalette.warmOrange,
                title: 'Записать с телефона',
                subtitle: 'Запись напрямую на микрофон iPhone / Android',
                onTap: () {
                  Navigator.pop(c);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Запись с микрофона телефона подключим на нативной сборке iOS')),
                  );
                },
              ),
              const SizedBox(height: 8),
              _AddOptionTile(
                icon: Icons.bluetooth_connected_rounded,
                accent: GlassPalette.indigo,
                title: 'С диктофона AIREC (Bluetooth)',
                subtitle: 'Подключиться к диктофону и забрать новые записи',
                onTap: () {
                  Navigator.pop(c);
                  setState(() => _tab = 1);
                },
              ),
              const SizedBox(height: 8),
              _AddOptionTile(
                icon: Icons.audio_file_outlined,
                accent: GlassPalette.teal,
                title: 'Аудиофайл с телефона',
                subtitle: 'Файлы, iCloud или записи из родного Диктофона (.m4a, .mp3, .wav, .ops)',
                onTap: () {
                  Navigator.pop(c);
                  _importFiles(source: RecordingSource.files, title: 'Выберите аудиофайлы');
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
    return AmbientBackdrop(
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _tab,
          children: [
            ListScreen(
              onOpenDevice: () => setState(() => _tab = 1),
              onAddRecording: _showAddMenu,
              importing: _importing,
            ),
            SettingsScreen(
              onSelectTab: (i) => setState(() => _tab = i.clamp(0, 1)),
              onImportFiles: () => _importFiles(
                source: RecordingSource.airec,
                title: 'Записи с диктофона AIREC',
              ),
              importing: _importing,
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(56, 0, 56, 14),
            child: GlassPill(
              padding: const EdgeInsets.all(5),
              color: Colors.white.withValues(alpha: 0.9),
              borderColor: Colors.white,
              child: Row(
                children: [
                  _NavDockItem(
                    icon: Icons.graphic_eq_rounded,
                    label: 'Записи',
                    active: _tab == 0,
                    onTap: () => setState(() => _tab = 0),
                  ),
                  _NavDockItem(
                    icon: Icons.tune_rounded,
                    label: 'Настройки',
                    active: _tab == 1,
                    onTap: () => setState(() => _tab = 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddOptionTile extends StatelessWidget {
  const _AddOptionTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      radius: 20,
      padding: const EdgeInsets.all(14),
      color: GlassPalette.bg,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: accent.withValues(alpha: 0.12),
            ),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12.5, height: 1.32, color: GlassPalette.textSecondary),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: GlassPalette.textMuted),
        ],
      ),
    );
  }
}

class _NavDockItem extends StatelessWidget {
  const _NavDockItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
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
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? GlassPalette.surfaceSubtle : Colors.transparent,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 19,
                color: active ? GlassPalette.textPrimary : GlassPalette.textMuted,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? GlassPalette.textPrimary : GlassPalette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
