import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'device_screen.dart';
import 'list_screen.dart';
import 'settings_screen.dart';

/// Общий каркас со светлой парящей стеклянной нижней панелью (Записи · Диктофон · Настройки)
/// и отдельной круглой акцентной кнопкой «+».
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _tab = widget.initialTab;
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
              const Padding(
                padding: EdgeInsets.fromLTRB(6, 0, 6, 14),
                child: Text(
                  'Добавить запись',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                ),
              ),
              _AddOptionTile(
                icon: Icons.mic_rounded,
                accent: GlassPalette.coral,
                title: 'Записать с телефона',
                subtitle: 'Запись напрямую на микрофон iPhone / Android',
                onTap: () {
                  Navigator.pop(c);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Запись с микрофона телефона подключим на нативной сборке iOS')),
                  );
                },
              ),
              const SizedBox(height: 10),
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
              const SizedBox(height: 10),
              _AddOptionTile(
                icon: Icons.audio_file_outlined,
                accent: GlassPalette.amber,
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
            ListScreen(onOpenDevice: () => setState(() => _tab = 1)),
            DeviceScreen(
              onImportUsb: () => _importFiles(
                source: RecordingSource.airec,
                title: 'Записи с диктофона AIREC',
              ),
              importing: _importing,
            ),
            SettingsScreen(onSelectTab: (i) => setState(() => _tab = i)),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Row(
              children: [
                Expanded(
                  child: GlassPill(
                    padding: const EdgeInsets.all(6),
                    color: Colors.white.withValues(alpha: 0.86),
                    borderColor: Colors.white,
                    child: Row(
                      children: [
                        _NavPillItem(
                          icon: Icons.graphic_eq_rounded,
                          label: 'Записи',
                          active: _tab == 0,
                          onTap: () => setState(() => _tab = 0),
                        ),
                        _NavPillItem(
                          icon: Icons.mic_none_rounded,
                          label: 'Диктофон',
                          active: _tab == 1,
                          onTap: () => setState(() => _tab = 1),
                        ),
                        _NavPillItem(
                          icon: Icons.tune_rounded,
                          label: 'Настройки',
                          active: _tab == 2,
                          onTap: () => setState(() => _tab = 2),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _ImportFab(importing: _importing, onTap: _showAddMenu),
              ],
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
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: accent.withValues(alpha: 0.12),
            ),
            child: Icon(icon, size: 22, color: accent),
          ),
          const SizedBox(width: 14),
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

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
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
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? GlassPalette.inkButton : Colors.transparent,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: active ? Colors.white : GlassPalette.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    color: active ? Colors.white : GlassPalette.textSecondary,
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

class _ImportFab extends StatelessWidget {
  const _ImportFab({required this.importing, required this.onTap});
  final bool importing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Добавить запись',
      child: GestureDetector(
        onTap: importing ? null : onTap,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: GlassPalette.indigo,
            boxShadow: [
              BoxShadow(
                color: GlassPalette.indigo.withValues(alpha: 0.36),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: importing
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.add_rounded, size: 28, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
