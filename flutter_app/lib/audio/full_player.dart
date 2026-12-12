/// The full player: the article's photo fills the top and blends into the controls; the cards of the
/// issue's recorded articles slide sideways, and Read along turns the cards into lyrics-style text that
/// follows the voice. Swipe down (or the arrow) to close; the sound carries on.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app/config.dart';
import '../app/icons.dart';
import '../app/nav.dart';
import '../app/theme.dart';
import '../data/issue.dart';
import '../data/store.dart';
import '../ui/widgets/common.dart';
import '../ui/widgets/controls.dart';
import '../util/format.dart';
import '../util/photos.dart';
import 'engine.dart';
import 'sheets.dart';

const _bg = Color(0xFFF7F6F1);

/// Opens the full player over whatever screen is showing (never twice).
Future<void> openFullPlayer([BuildContext? _]) async {
  final nav = Nav.key.currentState;
  if (nav == null || NavWatch.instance.top == 'player') return;
  if (AudioEngine.instance?.track == null) return;
  await nav.push(
    PageRouteBuilder<void>(
      settings: const RouteSettings(name: 'player'),
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, _, _) => const FullPlayer(),
      transitionsBuilder: (_, a, _, child) => SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic)),
        child: child,
      ),
    ),
  );
}

class FullPlayer extends StatefulWidget {
  const FullPlayer({super.key});

  @override
  State<FullPlayer> createState() => _FullPlayerState();
}

class _FullPlayerState extends State<FullPlayer> {
  final _photos = PhotoPicker();
  PageController? _pages;
  String? _slug;
  double _drag = 0;
  bool _userSwipe = false;

  AudioEngine get e => context.read<AudioEngine>();

  String _photo(Track t, {bool small = false}) {
    // the same photo the article's card uses on the issue page (one picker per screen, same keys, same order)
    if (_slug != t.slug) {
      _slug = t.slug;
      for (var k = 0; k < e.queue.length; k++) {
        _photos.take('card${t.slug}$k');
      }
    }
    final k = math.max(0, e.queue.indexWhere((q) => q.id == t.id));
    return _photos.path('card${t.slug}$k', small: small);
  }

  void _syncPage(AudioEngine e) {
    final i = e.queueIndex;
    final c = _pages;
    if (i < 0) return;
    if (c == null) {
      _pages = PageController(initialPage: i, viewportFraction: .56);
      return;
    }
    if (c.hasClients && !_userSwipe && (c.page ?? i.toDouble()).round() != i) {
      c.animateToPage(i, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    }
  }

  void _close() => Navigator.of(context).maybePop();

  void _openArticle() {
    final t = e.track;
    if (t == null) return;
    Navigator.of(context).pop();
    Nav.openPlaying(t.slug, t.id);
  }

  void _share(Track t) {
    SharePlus.instance.share(ShareParams(text: '${t.title} · ${t.issueLong}\n${SoiConfig.site}/issues/${t.slug}/'));
  }

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AudioEngine>();
    final store = context.watch<Store>();
    final t = e.track;
    if (t == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) _close();
      });
      return const ColoredBox(color: _bg);
    }
    _syncPage(e);
    final words = store.playerWords;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final h = MediaQuery.sizeOf(context).height;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: GestureDetector(
        onVerticalDragUpdate: (d) => setState(() => _drag = math.max(0, _drag + d.delta.dy)),
        onVerticalDragEnd: (d) {
          if (_drag > 110 || (d.primaryVelocity ?? 0) > 900) {
            _close();
          } else {
            setState(() => _drag = 0);
          }
        },
        child: AnimatedContainer(
          duration: Duration(milliseconds: _drag == 0 ? 220 : 0),
          transform: Matrix4.translationValues(0, _drag, 0),
          child: Material(
            color: _bg,
            child: Stack(
              children: [
                // the photo, blending into the page by 58% of the height
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: h * .62,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 600),
                    layoutBuilder: (cur, prev) => Stack(fit: StackFit.expand, children: [...prev, ?cur]),
                    child: ShaderMask(
                      key: ValueKey(t.id),
                      shaderCallback: (r) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black, Colors.black, Colors.transparent],
                        stops: [0, .55, .94],
                      ).createShader(r),
                      blendMode: BlendMode.dstIn,
                      child: Opacity(opacity: .62, child: Photo(_photo(t), cacheWidth: 1100)),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.only(top: top + 8, bottom: bottom + 18),
                    child: Column(
                      children: [
                        _TopRow(t: t, onClose: _close, onShare: () => _share(t)),
                        const SizedBox(height: 14),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 320),
                            child: words ? _Lyrics(key: const ValueKey('w'), e: e) : _Carousel(key: const ValueKey('c'), state: this),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _Titles(t: t),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _ReadAlongCard(
                            on: words,
                            onTap: () {
                              store.playerWords = !words;
                              if (!words && !e.playing) e.play();
                            },
                          ),
                        ),
                        const SizedBox(height: 18),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22),
                          child: _Seek(e: e),
                        ),
                        const SizedBox(height: 10),
                        _Controls(e: e),
                        const SizedBox(height: 18),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            children: [
                              Expanded(
                                child: _Card(big: rateLabel(e.rate), label: 'Speed', onTap: () => showSpeedSheet(context, e)),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: _Card(
                                  icon: SoiIcons.timer,
                                  label: e.sleep == Sleep.off ? 'Sleep' : 'Sleep on',
                                  on: e.sleep != Sleep.off,
                                  onTap: () => showSleepSheet(context, e),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: _Card(icon: SoiIcons.book, label: 'Article', onTap: _openArticle),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({required this.t, required this.onClose, required this.onShare});
  final Track t;
  final VoidCallback onClose, onShare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          RoundBtn(icon: SoiIcons.chevDown, label: 'Close the player', onTap: onClose),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .62), borderRadius: BorderRadius.circular(99)),
              child: Text(
                t.issueLong,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.tealDark),
              ),
            ),
          ),
          const SizedBox(width: 8),
          RoundBtn(icon: SoiIcons.shareUp, label: 'Share', onTap: onShare),
        ],
      ),
    );
  }
}

class _Carousel extends StatelessWidget {
  const _Carousel({super.key, required this.state});
  final _FullPlayerState state;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AudioEngine>();
    final c = state._pages!;
    return LayoutBuilder(
      builder: (context, box) {
        final cardH = math.min(box.maxHeight, 300.0);
        return NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n is ScrollStartNotification && n.dragDetails != null) state._userSwipe = true;
            if (n is ScrollEndNotification) state._userSwipe = false;
            return false;
          },
          child: PageView.builder(
            controller: c,
            itemCount: e.queue.length,
            onPageChanged: (i) {
              if (state._userSwipe && i != e.queueIndex && i < e.queue.length) e.playTrack(e.queue[i]);
            },
            itemBuilder: (context, i) => AnimatedBuilder(
              animation: c,
              builder: (context, child) {
                final p = c.hasClients && c.position.haveDimensions ? (c.page ?? i.toDouble()) : e.queueIndex.toDouble();
                final d = (i - p).clamp(-1.0, 1.0);
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, .001)
                    ..rotateY(-d * .32)
                    ..scaleByDouble(1 - d.abs() * .12, 1 - d.abs() * .12, 1, 1),
                  child: Opacity(opacity: 1 - d.abs() * .25, child: child),
                );
              },
              child: Center(
                child: Pressable(
                  label: '${e.queue[i].title}${i == e.queueIndex ? ', playing' : ''}',
                  onTap: () => i == e.queueIndex ? e.toggle() : e.playTrack(e.queue[i]),
                  child: Container(
                    width: cardH * .72,
                    height: cardH,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: const [BoxShadow(color: Color(0x4010262F), blurRadius: 30, offset: Offset(0, 16), spreadRadius: -12)],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Photo(state._photo(e.queue[i], small: true), cacheWidth: 600),
                          const Veil(from: .55, alpha: .45),
                          Positioned(
                            left: 16,
                            bottom: 10,
                            child: Text(
                              e.queue[i].num,
                              style: cita(44, w: FontWeight.w700, c: SoiColors.gold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Lyrics-style read-along: the sentence being spoken in dark ink, the ones before and after faded.
class _Lyrics extends StatelessWidget {
  const _Lyrics({super.key, required this.e});
  final AudioEngine e;

  @override
  Widget build(BuildContext context) {
    final t = e.track!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .8), borderRadius: BorderRadius.circular(28)),
        child: FutureBuilder<IssueData>(
          future: e.issues.load(t.slug),
          initialData: e.issues.ready[t.slug],
          builder: (context, snap) {
            final issue = snap.data;
            final a = issue?.article(t.id);
            if (issue == null || a == null) return const SizedBox.shrink();
            final texts = a.sentenceTexts;
            return ClipRect(
              child: ValueListenableBuilder<Duration>(
                valueListenable: e.position,
                builder: (context, pos, _) {
                  final k = t.sentenceAt(pos.inMilliseconds / 1000 + .45 * e.rate);
                  final from = math.max(0, k - 1);
                  final to = math.min(texts.length, math.max(k, 0) + 5);
                  return SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var s = from; s < to; s++)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => e.seekSentence(issue, a, s),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 260),
                                style: cita(19.5, h: 1.45, c: s == k ? const Color(0xFF12323E) : (s < k ? const Color(0x5512323E) : const Color(0x6612323E))),
                                child: Text(texts[s].trim()),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Titles extends StatelessWidget {
  const _Titles({required this.t});
  final Track t;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        children: [
          Text(
            t.kicker,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: jakarta(11.5, w: FontWeight.w800, c: SoiColors.olive, ls: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            t.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: cita(25, w: FontWeight.w500, h: 1.15, c: SoiColors.tealDark),
          ),
          const SizedBox(height: 6),
          Text(
            [if (t.author.isNotEmpty) t.author, 'Article ${t.articleIndex + 1} of ${t.articleCount}'].join(' · '),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: jakarta(13, c: SoiColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ReadAlongCard extends StatelessWidget {
  const _ReadAlongCard({required this.on, required this.onTap});
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: 'Read along ${on ? 'on' : 'off'}',
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: SoiColors.lineSoft),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: on ? SoiColors.teal : const Color(0xFFEEF3F4), borderRadius: BorderRadius.circular(11)),
              child: SoiIcon(SoiIcons.lines, size: 18, color: on ? SoiColors.gold : SoiColors.teal, stroke: 2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Read along',
                    style: jakarta(14.5, w: FontWeight.w700, c: SoiColors.tealDark),
                  ),
                  Text('See the words as they are spoken', style: jakarta(12.5, c: SoiColors.muted)),
                ],
              ),
            ),
            SoiSwitch(on: on, width: 44, height: 25, knobOn: Colors.white, onColor: SoiColors.teal),
          ],
        ),
      ),
    );
  }
}

class _Seek extends StatefulWidget {
  const _Seek({required this.e});
  final AudioEngine e;

  @override
  State<_Seek> createState() => _SeekState();
}

class _SeekState extends State<_Seek> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    return ValueListenableBuilder<Duration>(
      valueListenable: e.position,
      builder: (context, pos, _) {
        final total = e.duration.inMilliseconds / 1000;
        final f = _drag ?? e.fraction;
        final now = total * f;
        return Column(
          children: [
            LayoutBuilder(
              builder: (context, box) {
                void at(double x) => setState(() => _drag = (x / box.maxWidth).clamp(0.0, 1.0));
                return Semantics(
                  slider: true,
                  label: 'Position',
                  value: mmss(now),
                  increasedValue: mmss(now + 10),
                  decreasedValue: mmss(math.max(0, now - 10)),
                  onIncrease: () => e.skip(10),
                  onDecrease: () => e.skip(-10),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (d) => at(d.localPosition.dx),
                    onHorizontalDragUpdate: (d) => at(d.localPosition.dx),
                    onHorizontalDragEnd: (_) {
                      final v = _drag;
                      setState(() => _drag = null);
                      if (v != null) e.seekSeconds(total * v);
                    },
                    onTapUp: (d) => e.seekSeconds(total * (d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0)),
                    child: SizedBox(
                      width: double.infinity,
                      height: 28,
                      child: CustomPaint(painter: _SeekPainter(f, dragging: _drag != null)),
                    ),
                  ),
                );
              },
            ),
            Row(
              children: [
                Text(mmss(now), style: jakarta(12.5, c: SoiColors.muted)),
                const Spacer(),
                if (total > 0) Text('-${mmss(math.max(0, total - now))}', style: jakarta(12.5, c: SoiColors.muted)),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _SeekPainter extends CustomPainter {
  _SeekPainter(this.f, {required this.dragging});
  final double f;
  final bool dragging;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final p = Paint()
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(2, y), Offset(size.width - 2, y), p..color = const Color(0xFFE2DED0));
    final x = 2 + (size.width - 4) * f;
    canvas.drawLine(Offset(2, y), Offset(x, y), p..color = SoiColors.teal);
    final r = dragging ? 13.0 : 11.0;
    canvas.drawCircle(Offset(x, y), r + 3, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(x, y), r, Paint()..color = SoiColors.teal);
  }

  @override
  bool shouldRepaint(_SeekPainter old) => old.f != f || old.dragging != dragging;
}

class _Controls extends StatelessWidget {
  const _Controls({required this.e});
  final AudioEngine e;

  @override
  Widget build(BuildContext context) {
    Widget small(String icon, String label, VoidCallback? onTap) => Pressable(
      label: label,
      onTap: onTap,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(child: SoiIcon(icon, size: 24, color: onTap == null ? const Color(0x5512323E) : SoiColors.tealDark, stroke: 2)),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          small(SoiIcons.prev, 'Previous article', e.prevTrack == null && e.position.value.inSeconds < 3 ? null : e.previous),
          SkipBtn(forward: false, size: 42, onTap: () => e.skip(-10)),
          PlayBtn(playing: e.playing, loading: e.loading, size: 80, onTap: e.toggle),
          SkipBtn(forward: true, size: 42, onTap: () => e.skip(10)),
          small(SoiIcons.next, 'Next article', e.nextTrack == null ? null : e.next),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({this.big, this.icon, required this.label, this.on = false, required this.onTap});
  final String? big, icon;
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = on ? Colors.white : SoiColors.tealDark;
    return Pressable(
      label: label,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 58,
        decoration: BoxDecoration(
          color: on ? SoiColors.teal : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: on ? SoiColors.teal : SoiColors.lineSoft),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (big != null)
              Text(
                big!,
                style: jakarta(15, w: FontWeight.w800, c: fg, h: 1.1),
              )
            else
              SoiIcon(icon!, size: 20, color: on ? SoiColors.gold : fg, stroke: 2),
            const SizedBox(height: 3),
            Text(
              label,
              style: jakarta(12.5, w: FontWeight.w600, c: on ? Colors.white : SoiColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
