import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Экран «Диктофон» в светлом воздушном стиле: карточка AIREC, Bluetooth-подключение
/// и превью настроек устройства.
class DeviceScreen extends StatelessWidget {
  const DeviceScreen({super.key, required this.onImportUsb, required this.importing});

  final VoidCallback onImportUsb;
  final bool importing;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 116),
        children: [
          const Text(
            'Диктофон',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.9,
              color: GlassPalette.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            radius: 28,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: 78,
                        height: 78,
                        color: GlassPalette.bg,
                        child: Image.asset(
                          'assets/images/onboarding_device.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(Icons.mic_none_rounded, size: 36, color: GlassPalette.indigo),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'AIREC Recorder',
                            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: GlassPalette.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: GlassPalette.textMuted),
                              ),
                              const SizedBox(width: 7),
                              const Text(
                                'Bluetooth · Не подключён',
                                style: TextStyle(fontSize: 13, color: GlassPalette.textSecondary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Формат .ops · 16 кГц Opus',
                            style: TextStyle(fontSize: 12, color: GlassPalette.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: GlassPalette.inkButton,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Поиск AIREC по Bluetooth подключим после сборки в Xcode')),
                      );
                    },
                    icon: const Icon(Icons.bluetooth_searching_rounded, size: 20),
                    label: const Text('Подключить по Bluetooth', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: GlassPalette.textSecondary,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: importing ? null : onImportUsb,
                    icon: importing
                        ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.folder_open_rounded, size: 18),
                    label: const Text('Загрузить файлы вручную (.ops / .wav)'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'УПРАВЛЕНИЕ ПО BLUETOOTH',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                    color: GlassPalette.textSecondary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: GlassPalette.indigo.withValues(alpha: 0.1),
                ),
                child: const Text(
                  'Следующий этап',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: GlassPalette.indigo),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GlassCard(
            radius: 24,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: const Column(
              children: [
                _DeviceSpecRow(icon: Icons.sd_storage_outlined, title: 'Память диктофона', value: 'по BLE'),
                Divider(height: 1),
                _DeviceSpecRow(icon: Icons.graphic_eq_rounded, title: 'Чувствительность микрофона', value: '1–5'),
                Divider(height: 1),
                _DeviceSpecRow(icon: Icons.power_settings_new_rounded, title: 'Запись при включении', value: 'Boot rec'),
                Divider(height: 1),
                _DeviceSpecRow(icon: Icons.timer_outlined, title: 'Автовыключение', value: '30 мин'),
                Divider(height: 1),
                _DeviceSpecRow(icon: Icons.schedule_rounded, title: 'Синхронизация часов', value: 'авто'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Настройки хранятся во внутренней памяти AIREC и меняются по Bluetooth — подключим их после разбора BLE-протокола.',
              style: TextStyle(fontSize: 12.5, height: 1.4, color: GlassPalette.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceSpecRow extends StatelessWidget {
  const _DeviceSpecRow({required this.icon, required this.title, required this.value});
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: GlassPalette.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 14.5, color: GlassPalette.textPrimary)),
          ),
          Text(value, style: const TextStyle(fontSize: 13, color: GlassPalette.textMuted)),
        ],
      ),
    );
  }
}
