import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../theme.dart';

/// Стеклянный плеер записи: play/pause, ±10 с, перемотка, скорость 1×–2×.
class PlayerBar extends StatefulWidget {
  const PlayerBar({super.key, required this.player, required this.fallbackDuration});
  final AudioPlayer? player;
  final double fallbackDuration;

  @override
  State<PlayerBar> createState() => _PlayerBarState();
}

class _PlayerBarState extends State<PlayerBar> {
  static const _speeds = [1.0, 1.25, 1.5, 2.0];
  final _subs = <StreamSubscription<Object?>>[];
  Duration _pos = Duration.zero;
  double? _drag;

  AudioPlayer? get p => widget.player;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  @override
  void didUpdateWidget(covariant PlayerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player != widget.player) {
      _detach();
      _attach();
    }
  }

  void _attach() {
    final player = p;
    if (player == null) return;
    _subs
      ..add(player.positionStream.listen((d) => setState(() => _pos = d)))
      ..add(player.playerStateStream.listen((_) => setState(() {})))
      ..add(player.durationStream.listen((_) => setState(() {})));
  }

  void _detach() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  void _skip(int sec) {
    final player = p;
    if (player == null) return;
    final total = player.duration ?? Duration.zero;
    var t = _pos + Duration(seconds: sec);
    if (t < Duration.zero) t = Duration.zero;
    if (t > total) t = total;
    player.seek(t);
  }

  @override
  Widget build(BuildContext context) {
    final player = p;
    final hasAudio = player != null;
    final total = hasAudio ? (player.duration ?? Duration.zero).inMilliseconds / 1000 : widget.fallbackDuration;
    final pos = hasAudio ? (_drag ?? (_pos.inMilliseconds / 1000).clamp(0, total).toDouble()) : 0.0;
    final playing = hasAudio && player.playing && player.processingState != ProcessingState.completed;
    final speed = hasAudio ? player.speed : 1.0;

    return GlassCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      color: const Color(0x1AFFFFFF),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              activeTrackColor: GlassPalette.textPrimary,
              inactiveTrackColor: const Color(0x28FFFFFF),
              thumbColor: GlassPalette.textPrimary,
            ),
            child: Slider(
              value: total > 0 ? pos : 0,
              max: total > 0 ? total : 1,
              onChanged: hasAudio && total > 0 ? (v) => setState(() => _drag = v) : null,
              onChangeEnd: hasAudio
                  ? (v) {
                      player.seek(Duration(milliseconds: (v * 1000).round()));
                      setState(() => _drag = null);
                    }
                  : null,
            ),
          ),
          Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  timecode(pos),
                  style: const TextStyle(
                    fontSize: 12,
                    color: GlassPalette.textSecondary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Назад 10 с',
                icon: const Icon(Icons.replay_10_rounded, size: 22),
                color: hasAudio ? GlassPalette.textPrimary : GlassPalette.textMuted,
                onPressed: hasAudio ? () => _skip(-10) : null,
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: !hasAudio
                    ? null
                    : () {
                        if (playing) {
                          player.pause();
                        } else {
                          if (player.processingState == ProcessingState.completed) player.seek(Duration.zero);
                          player.play();
                        }
                      },
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasAudio ? GlassPalette.textPrimary : const Color(0x22FFFFFF),
                  ),
                  child: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 26,
                    color: hasAudio ? GlassPalette.bg : GlassPalette.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Вперёд 10 с',
                icon: const Icon(Icons.forward_10_rounded, size: 22),
                color: hasAudio ? GlassPalette.textPrimary : GlassPalette.textMuted,
                onPressed: hasAudio ? () => _skip(10) : null,
              ),
              const Spacer(),
              SizedBox(
                width: 48,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: !hasAudio
                        ? null
                        : () {
                            final i = _speeds.indexOf(player.speed);
                            player.setSpeed(_speeds[(i + 1) % _speeds.length]);
                            setState(() {});
                          },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      child: Text(
                        '${speed.toString().replaceAll(RegExp(r'\.0$'), '')}×',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: hasAudio ? GlassPalette.textPrimary : GlassPalette.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
