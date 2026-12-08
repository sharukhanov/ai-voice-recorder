import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';

/// Плеер записи: play/pause, ±10 с, перемотка, скорость.
class PlayerBar extends StatefulWidget {
  const PlayerBar({super.key, required this.player});
  final AudioPlayer player;

  @override
  State<PlayerBar> createState() => _PlayerBarState();
}

class _PlayerBarState extends State<PlayerBar> {
  static const _speeds = [1.0, 1.25, 1.5, 2.0];
  final _subs = <StreamSubscription<Object?>>[];
  Duration _pos = Duration.zero;
  double? _drag;

  AudioPlayer get p => widget.player;

  @override
  void initState() {
    super.initState();
    _subs
      ..add(p.positionStream.listen((d) => setState(() => _pos = d)))
      ..add(p.playerStateStream.listen((_) => setState(() {})))
      ..add(p.durationStream.listen((_) => setState(() {})));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  void _skip(int sec) {
    final total = p.duration ?? Duration.zero;
    var t = _pos + Duration(seconds: sec);
    if (t < Duration.zero) t = Duration.zero;
    if (t > total) t = total;
    p.seek(t);
  }

  @override
  Widget build(BuildContext context) {
    final total = (p.duration ?? Duration.zero).inMilliseconds / 1000;
    final pos = _drag ?? (_pos.inMilliseconds / 1000).clamp(0, total).toDouble();
    final playing = p.playing && p.processingState != ProcessingState.completed;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Column(
        children: [
          Slider(
            value: total > 0 ? pos : 0,
            max: total > 0 ? total : 1,
            onChanged: total > 0 ? (v) => setState(() => _drag = v) : null,
            onChangeEnd: (v) {
              p.seek(Duration(milliseconds: (v * 1000).round()));
              setState(() => _drag = null);
            },
          ),
          Row(
            children: [
              SizedBox(width: 56, child: Text(timecode(pos), style: Theme.of(context).textTheme.bodySmall)),
              const Spacer(),
              IconButton(tooltip: 'Назад 10 с', icon: const Icon(Icons.replay_10), onPressed: () => _skip(-10)),
              IconButton.filled(
                iconSize: 32,
                tooltip: playing ? 'Пауза' : 'Слушать',
                icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                onPressed: () {
                  if (playing) {
                    p.pause();
                  } else {
                    if (p.processingState == ProcessingState.completed) p.seek(Duration.zero);
                    p.play();
                  }
                },
              ),
              IconButton(tooltip: 'Вперёд 10 с', icon: const Icon(Icons.forward_10), onPressed: () => _skip(10)),
              const Spacer(),
              SizedBox(
                width: 56,
                child: TextButton(
                  onPressed: () {
                    final i = _speeds.indexOf(p.speed);
                    p.setSpeed(_speeds[(i + 1) % _speeds.length]);
                    setState(() {});
                  },
                  child: Text('${p.speed.toString().replaceAll(RegExp(r'\.0$'), '')}×'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
