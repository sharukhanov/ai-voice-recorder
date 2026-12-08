import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Экран «Диктофон» в духе Hydroflask: тактильная карточка AIREC, быстрый импорт по USB-C
/// и превью настроек устройства, которые заработают после разбора Bluetooth.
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
              fontSize: 32,
              fontWeight: FontWeight.w300,
              letterSpacing: -0.6,
              color: GlassPalette.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          // Карточка физического устройства AIREC
          GlassCard(
            radius: 28,
            padding: const EdgeInsets.all(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF1D2436).withValues(alpha: 0.72),
                const Color(0xFF10131C).withValues(alpha: 0.85),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Силуэт тонкого диктофона AIREC
                    Container(
                      width: 58,
                      height: 86,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF2B2F3D), Color(0xFF12141B)],
                        ),
                        border: Border.all(color: const Color(0x38FFFFFF)),
                        boxShadow: const [
                          BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, 8)),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              'AIREC',
                              style: TextStyle(
                                fontSize: 8,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w700,
                                color: GlassPalette.textPrimary.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                          Container(
                            width: 14,
                            height: 14,
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: GlassPalette.amber.withValues(alpha: 0.8), width: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'AIREC Recorder',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: GlassPalette.emerald),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Режим USB‑C (флешка)',
                                style: TextStyle(fontSize: 13, color: GlassPalette.textSecondary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Формат .ops · 16 кГц Opus',
                            style: TextStyle(fontSize: 12, color: GlassPalette.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: GlassPalette.textPrimary,
                      foregroundColor: GlassPalette.bg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: importing ? null : onImportUsb,
                    icon: importing
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: GlassPalette.bg),
                          )
                        : const Icon(Icons.usb_rounded, size: 20),
                    label: const Text(
                      'Забрать записи по USB‑C',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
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
              GlassPill(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                color: GlassPalette.indigo.withValues(alpha: 0.22),
                borderColor: GlassPalette.indigo.withValues(alpha: 0.5),
                child: const Text('Следующий этап', style: TextStyle(fontSize: 11, color: GlassPalette.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GlassCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Column(
              children: const [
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
              'Настройки хранятся во внутренней памяти AIREC и меняются только по Bluetooth — подключим их после разбора BLE-протокола.',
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
