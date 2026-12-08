import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../store.dart';
import '../theme.dart';
import 'device_screen.dart';
import 'list_screen.dart';
import 'settings_screen.dart';

/// Общий каркас с парящей стеклянной нижней панелью (Записи · Диктофон · Настройки)
/// и отдельной круглой акцентной кнопкой «+» (как в Patchbay / Smart Ring).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  bool _importing = false;

  Future<void> _importFiles() async {
    if (_importing) return;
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
      if (mounted && res.added > 0) setState(() => _tab = 0);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Не удалось добавить записи: $e')));
    } finally {
      if (mounted) setState(() => _importing = false);
    }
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
            DeviceScreen(onImportUsb: _importFiles, importing: _importing),
            const SettingsScreen(),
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
                    color: const Color(0xCC141722),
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
                _ImportFab(importing: _importing, onTap: _importFiles),
              ],
            ),
          ),
        ),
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
            color: active ? const Color(0x28FFFFFF) : Colors.transparent,
            border: active ? Border.all(color: GlassPalette.border) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: active ? GlassPalette.textPrimary : GlassPalette.textSecondary,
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
                    color: active ? GlassPalette.textPrimary : GlassPalette.textSecondary,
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
      message: 'Добавить записи с диктофона',
      child: GestureDetector(
        onTap: importing ? null : onTap,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [GlassPalette.indigo, GlassPalette.amber],
            ),
            boxShadow: [
              BoxShadow(
                color: GlassPalette.indigo.withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
            border: Border.all(color: const Color(0x55FFFFFF)),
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
