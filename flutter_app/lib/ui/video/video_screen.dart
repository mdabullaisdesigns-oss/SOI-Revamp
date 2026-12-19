/// The "How to use SOI" videos (site.js `.soi-vid`): full screen on dark teal, "k of 4 · title" on top,
/// the magazine audio pauses, and at the end the next guide follows after 3 seconds.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../app/config.dart';
import '../../app/icons.dart';
import '../../app/theme.dart';
import '../../audio/engine.dart';
import '../../data/store.dart';
import '../widgets/common.dart';

const soiVideos = [
  ('soi-intro', 'Spirit of Islam, now as an app and website'),
  ('guide-1-read-along', 'Listen with read-along'),
  ('guide-2-offline', 'Save issues for offline'),
  ('guide-3-quizzes', 'Earn gems with quizzes'),
  ('guide-4-share', 'Share an article'),
];

class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key, required this.name, this.stream = true});

  final String name;

  /// screenshots show the poster only
  final bool stream;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

enum _End { none, next, last }

class _VideoScreenState extends State<VideoScreen> {
  late final List<(String, String)> _list = widget.name == 'soi-intro' ? [soiVideos.first] : soiVideos.sublist(1);
  late int _k = _list.indexWhere((v) => v.$1 == widget.name).clamp(0, _list.length - 1);
  VideoPlayerController? _v;
  bool _failed = false, _controls = true;
  _End _end = _End.none;
  int _left = 3;
  Timer? _timer, _hide;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AudioEngine>().pause(); // the magazine audio waits
      _load(_k);
    });
  }

  Future<void> _load(int i) async {
    _timer?.cancel();
    final old = _v;
    setState(() {
      _k = i;
      _end = _End.none;
      _failed = false;
      _v = null;
    });
    await old?.dispose();
    if (!widget.stream) return;
    final v = VideoPlayerController.networkUrl(Uri.parse('${SoiConfig.site}/media/video/${_list[i].$1}.mp4'));
    _v = v;
    v.addListener(_tick);
    try {
      await v.initialize();
      if (!mounted || _v != v) return;
      setState(() {});
      await v.play();
      _autoHide();
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
      toast(context, 'This video could not load. Please try again later.');
    }
  }

  bool _endedSeen = false;
  void _tick() {
    final v = _v;
    if (v == null || !mounted) return;
    final ended =
        v.value.isInitialized &&
        v.value.duration > Duration.zero &&
        v.value.position >= v.value.duration - const Duration(milliseconds: 150) &&
        !v.value.isPlaying;
    if (ended && !_endedSeen) {
      _endedSeen = true;
      _ended();
    } else if (!ended) {
      _endedSeen = false;
    }
    setState(() {});
  }

  void _ended() {
    context.read<Store>().markVideo(_list[_k].$1);
    if (_k + 1 < _list.length) {
      setState(() {
        _end = _End.next;
        _left = 3;
        _controls = true;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        setState(() => _left--);
        if (_left <= 0) {
          t.cancel();
          _load(_k + 1);
        }
      });
    } else if (_list.length > 1) {
      setState(() => _end = _End.last);
    }
  }

  void _autoHide() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && (_v?.value.isPlaying ?? false)) setState(() => _controls = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hide?.cancel();
    _v?.removeListener(_tick);
    _v?.dispose();
    super.dispose();
  }

  String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final it = _list[_k];
    final v = _v;
    final ready = v != null && v.value.isInitialized;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E2530),
        body: Padding(
          padding: EdgeInsets.only(top: mq.padding.top, bottom: mq.padding.bottom),
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 14, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _list.length > 1 ? '${_k + 1} of ${_list.length} · ${it.$2}' : it.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: jakarta(13.5, w: FontWeight.w600, c: SoiColors.cream),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Pressable(
                          label: 'Close video',
                          onTap: () => Navigator.of(context).maybePop(),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), shape: BoxShape.circle),
                            child: const Center(child: SoiIcon(SoiIcons.close, size: 20, color: Colors.white, stroke: 2)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: ready ? v.value.aspectRatio : 9 / 16,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: GestureDetector(
                              onTap: () {
                                setState(() => _controls = !_controls);
                                if (_controls) _autoHide();
                              },
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  const ColoredBox(color: Colors.black),
                                  if (ready)
                                    VideoPlayer(v)
                                  else
                                    Image.asset('assets/photos/video/${it.$1}.webp', fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()),
                                  if (!ready && !_failed && widget.stream) const Center(child: CircularProgressIndicator(color: SoiColors.gold)),
                                  if (ready) _overlay(v),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_end != _End.none) Positioned(left: 0, right: 0, bottom: 28, child: Center(child: _next())),
            ],
          ),
        ),
      ),
    );
  }

  Widget _overlay(VideoPlayerController v) {
    final val = v.value;
    final frac = val.duration.inMilliseconds == 0 ? 0.0 : val.position.inMilliseconds / val.duration.inMilliseconds;
    return AnimatedOpacity(
      opacity: _controls ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      child: IgnorePointer(
        ignoring: !_controls,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00000000), Color(0x00000000), Color(0x99000000)],
              stops: [0, .6, 1],
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Pressable(
                  label: val.isPlaying ? 'Pause' : 'Play',
                  onTap: () {
                    val.isPlaying ? v.pause() : v.play();
                    _autoHide();
                  },
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .4), shape: BoxShape.circle),
                    child: Center(child: SoiIcon(val.isPlaying ? SoiIcons.pause : SoiIcons.play, size: 26, color: Colors.white, filled: true)),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Row(
                  children: [
                    Text(
                      _fmt(val.position),
                      style: jakarta(12, w: FontWeight.w700, c: Colors.white),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                          overlayShape: SliderComponentShape.noOverlay,
                          activeTrackColor: SoiColors.gold,
                          inactiveTrackColor: Colors.white.withValues(alpha: .3),
                          thumbColor: SoiColors.gold,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Slider(
                            value: frac.clamp(0.0, 1.0),
                            semanticFormatterCallback: (_) => '${_fmt(val.position)} of ${_fmt(val.duration)}',
                            onChanged: (x) {
                              v.seekTo(val.duration * x);
                              _autoHide();
                            },
                          ),
                        ),
                      ),
                    ),
                    Text(
                      _fmt(val.duration),
                      style: jakarta(12, w: FontWeight.w700, c: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _next() {
    final last = _end == _End.last;
    Widget btn(String t, VoidCallback onTap, {bool gold = false}) => Pressable(
      label: t,
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(color: gold ? SoiColors.gold : Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(99)),
        child: Center(
          widthFactor: 1,
          child: Text(
            t,
            style: jakarta(13.5, w: FontWeight.w700, c: gold ? SoiColors.tealDark : Colors.white),
          ),
        ),
      ),
    );
    return Container(
      width: (MediaQuery.of(context).size.width * .92).clamp(0, 380),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: SoiColors.tealDark.withValues(alpha: .96),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 40, offset: Offset(0, 20), spreadRadius: -16)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: last
                ? Text(
                    'That was the last guide',
                    style: jakarta(12.5, w: FontWeight.w600, c: SoiColors.cream.withValues(alpha: .75)),
                  )
                : Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Up next in '),
                        TextSpan(
                          text: '$_left',
                          style: const TextStyle(color: SoiColors.gold, fontWeight: FontWeight.w800),
                        ),
                        const TextSpan(text: ' s'),
                      ],
                    ),
                    style: jakarta(12.5, w: FontWeight.w600, c: SoiColors.cream.withValues(alpha: .75)),
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            last ? 'You’re all set' : _list[_k + 1].$2,
            textAlign: TextAlign.center,
            style: cita(21, c: Colors.white),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: last
                ? [btn('Close', () => Navigator.of(context).maybePop(), gold: true), const SizedBox(width: 8), btn('Watch again', () => _load(0))]
                : [
                    btn('Play now', () => _load(_k + 1), gold: true),
                    const SizedBox(width: 8),
                    btn('Cancel', () {
                      _timer?.cancel();
                      setState(() => _end = _End.none);
                    }),
                  ],
          ),
        ],
      ),
    );
  }
}
