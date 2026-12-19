/// The listening bar: one bar for the whole app, above every screen. It sits just above the tab bar on the
/// tabs screen and at the very bottom elsewhere. While a recording plays it is the full bar; once paused it
/// folds into a slim one-line bar, and it goes away when closed. It hides on screens with their own player or
/// a full-screen view (full player, quiz, welcome, PDF, video) and while the keyboard is open.
/// Tapping it opens the article that is playing, at the sentence being read; the cover (or a swipe up)
/// opens the full player.
library;

import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/icons.dart';
import '../app/nav.dart';
import '../app/theme.dart';
import '../data/store.dart';
import '../ui/widgets/common.dart';
import '../ui/widgets/controls.dart';
import 'engine.dart';
import 'full_player.dart';

const _barH = 126.0; // padding 10 + row 30 + 10 + row 50 + 10 + steps 4 + padding 12
const _miniH = 64.0; // padding 7 + row 50 + padding 7
const _countdownH = 48.0;
const _tabBarSpace = 66 + 12 + 8.0; // the tab bar, its gap to the edge, and a gap above it

const _hiddenOn = {'player', 'quiz', 'welcome', 'pdf', 'video'};

/// paused (not loading, no error, no countdown to the next article): the slim bar
bool _mini(AudioEngine e) => !e.playing && !e.loading && e.error == null && e.countdown == null;

/// the bar's height as it stands
double barHeight(AudioEngine e) => e.track == null ? 0 : (_mini(e) ? _miniH : _barH + (e.countdown != null ? _countdownH : 0));

/// whether the bar is on screen now
bool barShown(BuildContext context, AudioEngine e) =>
    e.track != null && !_hiddenOn.contains(NavWatch.instance.top) && MediaQuery.viewInsetsOf(context).bottom == 0;

/// Space to leave at the end of a scrolling page so its last lines are not under the bar.
class BarSpace extends StatelessWidget {
  const BarSpace({super.key, this.extra = 0, this.tabs = false});

  /// space wanted anyway (with no bar)
  final double extra;

  /// the page sits above the tab bar, which already leaves its own space
  final bool tabs;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AudioEngine>();
    final safe = MediaQuery.paddingOf(context).bottom;
    if (e.track == null) return SizedBox(height: extra + (tabs ? 0 : safe));
    return AnimatedContainer(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic, height: (tabs ? 0 : safe + 14) + barHeight(e) + extra);
  }
}

class ListeningBar extends StatelessWidget {
  const ListeningBar({super.key});

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AudioEngine>();
    return ListenableBuilder(
      listenable: NavWatch.instance,
      builder: (context, _) {
        final route = NavWatch.instance.top;
        final show = barShown(context, e);
        final safe = MediaQuery.paddingOf(context).bottom;
        final bottom = route == '/' ? safe + _tabBarSpace : safe + 14;
        toastBottom = show ? bottom + barHeight(e) + 10 : 104;
        return AnimatedPositioned(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          left: 12,
          right: 12,
          bottom: show ? bottom : -_barH - 40,
          child: AnimatedOpacity(
            opacity: show ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            child: IgnorePointer(
              ignoring: !show,
              child: e.track == null
                  ? const SizedBox(height: _barH)
                  : AnimatedSize(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.bottomCenter,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        layoutBuilder: (cur, prev) => Stack(alignment: Alignment.bottomCenter, children: [...prev, ?cur]),
                        child: _mini(e) ? _MiniBar(key: const ValueKey('mini'), e: e) : _Bar(key: const ValueKey('full'), e: e),
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

/// the paused bar: one line with the cover, the title, play and close. Tapping it still opens the article.
class _MiniBar extends StatelessWidget {
  const _MiniBar({super.key, required this.e});
  final AudioEngine e;

  @override
  Widget build(BuildContext context) {
    final t = e.track!;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.1,
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          container: true,
          button: true,
          label: 'Listening bar, paused. ${t.title}. Double tap to open the article.',
          onTap: () => Nav.openPlaying(t.slug, t.id),
          customSemanticsActions: {const CustomSemanticsAction(label: 'Open the full player'): openFullPlayer},
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: () => Nav.openPlaying(t.slug, t.id),
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) < -250) openFullPlayer();
            },
            child: Container(
              height: _miniH,
              padding: const EdgeInsets.fromLTRB(7, 7, 8, 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: SoiColors.track),
                boxShadow: const [BoxShadow(color: Color(0x8C10262F), blurRadius: 30, offset: Offset(0, 14), spreadRadius: -16)],
              ),
              child: Row(
                children: [
                  Pressable(
                    label: 'Open the player',
                    onTap: openFullPlayer,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.asset(
                        t.cover,
                        width: 36,
                        height: 50,
                        fit: BoxFit.cover,
                        cacheWidth: 108,
                        errorBuilder: (_, _, _) => Container(width: 36, height: 50, color: SoiColors.teal),
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: jakarta(14, w: FontWeight.w700, c: SoiColors.tealDark),
                        ),
                        const SizedBox(height: 2),
                        ValueListenableBuilder<Duration>(
                          valueListenable: e.position,
                          builder: (context, _, _) => Text(
                            e.minutesLeft > 0 ? 'Paused · ${e.minutesLeft} min left' : 'Paused',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: jakarta(11.5, w: FontWeight.w600, c: SoiColors.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _Ring(e: e),
                  Pressable(
                    label: 'Stop and close',
                    onTap: e.close,
                    child: Container(
                      width: 40,
                      height: 48,
                      alignment: Alignment.center,
                      child: Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: SoiColors.sheet, shape: BoxShape.circle),
                        child: const SoiIcon(SoiIcons.close, size: 15, color: SoiColors.tealDark, stroke: 2.2),
                      ),
                    ),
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

class _Bar extends StatelessWidget {
  const _Bar({super.key, required this.e});
  final AudioEngine e;

  @override
  Widget build(BuildContext context) {
    final t = e.track!;
    // the bar keeps its size on every screen (pages leave room for it), so its text grows only a little
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.1,
      child: Material(
        type: MaterialType.transparency,
        // TalkBack reads the bar as one labelled button; the swipe up to the full player is offered as an action
        child: Semantics(
          container: true,
          button: true,
          label: 'Listening bar. ${t.title}. Double tap to open the article.',
          onTap: () => Nav.openPlaying(t.slug, t.id),
          customSemanticsActions: {const CustomSemanticsAction(label: 'Open the full player'): openFullPlayer},
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: () => Nav.openPlaying(t.slug, t.id),
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) < -250) openFullPlayer();
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: SoiColors.track),
                boxShadow: const [BoxShadow(color: Color(0x8C10262F), blurRadius: 38, offset: Offset(0, 18), spreadRadius: -16)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // row 1: state, minutes left, Autoplay, close
                  SizedBox(
                    height: 30,
                    child: Row(
                      children: [
                        _Dot(on: e.playing),
                        const SizedBox(width: 8),
                        Text(
                          e.playing || e.loading ? 'Listening now' : 'Paused',
                          style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.tealDark),
                        ),
                        const SizedBox(width: 8),
                        ValueListenableBuilder<Duration>(
                          valueListenable: e.position,
                          builder: (context, _, _) => e.minutesLeft > 0
                              ? Text(
                                  '${e.minutesLeft} min left',
                                  style: jakarta(12, w: FontWeight.w800, c: SoiColors.green),
                                )
                              : const SizedBox.shrink(),
                        ),
                        const Spacer(),
                        Pressable(
                          label: 'Autoplay ${e.autoplay ? 'on' : 'off'}',
                          onTap: () {
                            final on = !e.autoplay;
                            e.setAutoplay(on);
                            toast(context, on ? 'Autoplay on: the next article plays after 3 seconds' : 'Autoplay off');
                          },
                          child: Container(
                            height: 28,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(color: const Color(0xFFF1EFE6), borderRadius: BorderRadius.circular(99)),
                            child: Row(
                              children: [
                                SoiSwitch(on: e.autoplay),
                                const SizedBox(width: 7),
                                Text(
                                  'Autoplay',
                                  style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.tealDark),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Pressable(
                          label: 'Stop and close',
                          onTap: e.close,
                          child: Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: SoiColors.sheet, shape: BoxShape.circle),
                            child: const SoiIcon(SoiIcons.close, size: 15, color: SoiColors.tealDark, stroke: 2.2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (e.countdown != null) _Countdown(e: e),
                  const SizedBox(height: 10),
                  // row 2: cover, title, play ring
                  SizedBox(
                    height: 50,
                    child: Row(
                      children: [
                        Pressable(
                          label: 'Open the player',
                          onTap: openFullPlayer,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.asset(
                              t.cover,
                              width: 36,
                              height: 50,
                              fit: BoxFit.cover,
                              cacheWidth: 108,
                              errorBuilder: (_, _, _) => Container(width: 36, height: 50, color: SoiColors.teal),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: jakarta(14.5, w: FontWeight.w700, c: SoiColors.tealDark),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                e.error != null ? 'Could not play. Tap play to try again.' : t.place,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: jakarta(11.5, w: FontWeight.w500, c: e.error != null ? SoiColors.crimson : SoiColors.muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        _Ring(e: e),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _Steps(e: e),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = on ? SoiColors.green : SoiColors.gold;
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c,
        boxShadow: [BoxShadow(color: c.withValues(alpha: .18), spreadRadius: 4)],
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.e});
  final AudioEngine e;

  @override
  Widget build(BuildContext context) {
    final n = e.nextTrack;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      height: 40,
      padding: const EdgeInsets.only(left: 12, right: 6),
      decoration: BoxDecoration(color: SoiColors.sheet, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Next in '),
                  TextSpan(
                    text: '${e.countdown}',
                    style: jakarta(12.5, w: FontWeight.w800, c: SoiColors.tealDark),
                  ),
                  TextSpan(text: ' s · ${n?.title ?? ''}'),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: jakarta(12.5, w: FontWeight.w500, c: SoiColors.tealDark),
            ),
          ),
          Pressable(
            label: 'Play the next article now',
            onTap: e.playNow,
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(99)),
              child: Text(
                'Play now',
                style: jakarta(12, w: FontWeight.w700, c: Colors.white),
              ),
            ),
          ),
          Pressable(
            label: 'Cancel',
            onTap: e.cancelCountdown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text(
                'Cancel',
                style: jakarta(12, w: FontWeight.w700, c: SoiColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// play / pause inside a gold ring that fills as the article plays
class _Ring extends StatelessWidget {
  const _Ring({required this.e});
  final AudioEngine e;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: e.playing ? 'Pause' : 'Play',
      onTap: e.toggle,
      scale: .92,
      child: SizedBox(
        width: 50,
        height: 50,
        child: ValueListenableBuilder<Duration>(
          valueListenable: e.position,
          builder: (context, _, child) => CustomPaint(painter: _RingPainter(e.fraction), child: child),
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: SoiColors.teal, shape: BoxShape.circle),
              child: e.loading
                  ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Padding(
                      padding: EdgeInsets.only(left: e.playing ? 0 : 2),
                      child: SoiIcon(e.playing ? SoiIcons.pause : SoiIcons.play, size: 15, color: Colors.white, filled: true),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.p);
  final double p;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 2;
    final c = size.center(Offset.zero);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..color = SoiColors.track;
    canvas.drawCircle(c, r, base);
    if (p > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * p,
        false,
        base
          ..color = SoiColors.gold
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => (old.p - p).abs() > .002;
}

/// one segment for each recorded article of the issue: teal when finished, gold for the one playing
class _Steps extends StatelessWidget {
  const _Steps({required this.e});
  final AudioEngine e;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final q = e.queue;
    final k = e.queueIndex;
    if (q.length < 2) return const SizedBox(height: 4);
    final fr = store.artFrac(e.track!.slug);
    return SizedBox(
      height: 4,
      child: ValueListenableBuilder<Duration>(
        valueListenable: e.position,
        builder: (context, _, _) => Row(
          children: [
            for (var j = 0; j < q.length; j++) ...[
              if (j > 0) const SizedBox(width: 3),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: Stack(
                    children: [
                      Container(color: SoiColors.track),
                      FractionallySizedBox(
                        widthFactor: j == k ? e.fraction : ((fr[q[j].id] ?? 0) >= .97 ? 1 : (fr[q[j].id] ?? 0)),
                        child: Container(color: j == k ? SoiColors.gold : SoiColors.teal),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
