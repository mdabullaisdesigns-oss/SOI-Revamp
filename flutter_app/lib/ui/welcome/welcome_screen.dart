/// The welcome tour (`#soi-x-welcome` in app/src/experience.js): five slides on nature photos that move on by
/// themselves, then the sign-in slide. Shown once on first launch, and again from the menu.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/icons.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../../data/store.dart';
import '../../util/photos.dart';
import '../profile/sign_in.dart';
import '../widgets/common.dart';

const _covers = ['2026-07', '2026-09', '2026-11'];

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.start = 0, this.auto = true, this.onDone});

  final int start;

  /// screenshots hold each slide still
  final bool auto;

  /// on first launch the tour sits over Home; otherwise it was pushed and pops itself
  final VoidCallback? onDone;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with TickerProviderStateMixin {
  static const n = 5; // slides before the sign-in slide
  late int _at = widget.start;
  Timer? _timer;
  late final _bar = AnimationController(vsync: this, duration: const Duration(milliseconds: 6000));
  late final _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400));

  @override
  void initState() {
    super.initState();
    _show(_at);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bar.dispose();
    _in.dispose();
    super.dispose();
  }

  void _show(int k) {
    _timer?.cancel();
    setState(() => _at = k.clamp(0, n));
    if (!widget.auto) {
      _in.value = 1;
      _bar.value = .35;
      return;
    }
    _in.forward(from: 0);
    _bar.forward(from: 0);
    if (_at < n) _timer = Timer(Duration(milliseconds: _at == 0 ? 4200 : 6500), () => _show(_at + 1));
  }

  void _done() {
    _timer?.cancel();
    context.read<Store>().setWelcomed();
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final top = mq.padding.top, bottom = mq.padding.bottom;
    final last = _at == n;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: widget.onDone == null,
        child: Scaffold(
          backgroundColor: const Color(0xFF10262F),
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v.abs() > 200) _show(_at + (v < 0 ? 1 : -1));
            },
            child: Stack(
              children: [
                for (var k = 0; k <= n; k++)
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: k != _at,
                      child: AnimatedOpacity(
                        opacity: k == _at ? 1 : 0,
                        duration: const Duration(milliseconds: 700),
                        child: TickerMode(enabled: k == _at, child: _slide(k, top, bottom)),
                      ),
                    ),
                  ),
                if (!last) ...[
                  // story bars
                  Positioned(
                    top: top + 16,
                    left: 18,
                    right: 18,
                    child: Row(
                      children: [
                        for (var k = 0; k < n; k++) ...[
                          if (k > 0) const SizedBox(width: 5),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: Container(
                                height: 3,
                                color: Colors.white.withValues(alpha: .28),
                                alignment: Alignment.centerLeft,
                                child: k < _at
                                    ? Container(color: Colors.white)
                                    : k == _at
                                    ? AnimatedBuilder(
                                        animation: _bar,
                                        builder: (_, _) => FractionallySizedBox(
                                          widthFactor: _bar.value,
                                          child: Container(color: Colors.white),
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // back · Continue · forward
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: bottom + 28,
                    child: Row(
                      children: [
                        Visibility(
                          visible: _at > 0,
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          child: _circle(SoiIcons.chevLeft, 'Previous', () => _show(_at - 1), fill: false),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Pressable(
                            scale: .98,
                            label: _at == 0 ? 'Begin' : (_at == n - 1 ? 'Get started' : 'Continue'),
                            onTap: () => _show(_at + 1),
                            child: Container(
                              height: 58,
                              decoration: BoxDecoration(color: SoiColors.gold, borderRadius: BorderRadius.circular(99)),
                              child: Center(
                                child: Text(
                                  _at == 0 ? 'Begin' : (_at == n - 1 ? 'Get started' : 'Continue'),
                                  style: jakarta(16, w: FontWeight.w700, c: SoiColors.tealDark),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _circle(SoiIcons.chevRight, 'Next', () => _show(_at + 1), fill: true),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _circle(String icon, String label, VoidCallback onTap, {required bool fill}) => Pressable(
    label: label,
    onTap: onTap,
    child: Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill ? Colors.white.withValues(alpha: .1) : null,
        border: Border.all(color: Colors.white.withValues(alpha: .35), width: 1.5),
      ),
      child: Center(child: SoiIcon(icon, size: 22, color: Colors.white, stroke: 1.9)),
    ),
  );

  static const _heads = [
    ('', '', ''),
    ('The archive', 'Every issue since 2013, in your pocket', 'Save any issue on your phone and read it without internet.'),
    ('Listen', 'Listen to every article', 'The text follows the voice, and it keeps playing with the screen off.'),
    ('Reflect', 'Wisdom to share', 'Quotes on beautiful pictures to keep and send to the people you love.'),
    ('Grow', 'Grow a little every day', 'Your progress, a short quiz after each issue, and gems as you go.'),
  ];

  /// rises into place `delay` ms after the slide shows
  Widget _rise(int delay, Widget child, {int ms = 800, double dy = 18}) => AnimatedBuilder(
    animation: _in,
    builder: (_, c) {
      final t = Curves.easeOutCubic.transform(((_in.value * 3400 - delay) / ms).clamp(0.0, 1.0));
      return Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, dy * (1 - t)), child: c),
      );
    },
    child: child,
  );

  double _t(int delay, int ms) => ((_in.value * 3400 - delay) / ms).clamp(0.0, 1.0);

  Widget _slide(int k, double top, double bottom) {
    final sign = k == n;
    final content = context.read<Content>();
    Widget art;
    Widget? txt;
    switch (k) {
      case 0:
        art = _logo(big: true);
      case 1:
        art = _stack();
      case 2:
        art = _listen();
      case 3:
        art = _quotes(content);
      case 4:
        art = _grow();
      default:
        art = _logo(big: false);
    }
    if (sign) {
      txt = Column(
        children: [
          _rise(
            0,
            Text(
              'Welcome',
              textAlign: TextAlign.center,
              style: cita(32, h: 1.12, c: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          _rise(
            150,
            Text(
              'Sign in to keep your progress, saved articles and gems on every phone and on the website.',
              textAlign: TextAlign.center,
              style: jakarta(14.5, h: 1.55, c: Colors.white.withValues(alpha: .8)),
            ),
          ),
          const SizedBox(height: 18),
          _rise(
            300,
            Column(
              children: [
                SignButton(kind: 'google', onTap: () => _sign('google')),
                const SizedBox(height: 10),
                SignButton(kind: 'email', onDark: true, onTap: () => _sign('email')),
                const SizedBox(height: 14),
                Pressable(
                  label: 'Not now, just read',
                  onTap: _done,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'Not now – just read',
                      style: jakarta(14, w: FontWeight.w600, c: Colors.white.withValues(alpha: .7)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (k > 0) {
      final h = _heads[k];
      final title = k == 1 && content.issues.length > 20 ? '${content.issues.length} issues since 2013, in your pocket' : h.$2;
      txt = Column(
        children: [
          _rise(0, Text(h.$1.toUpperCase(), style: kicker(11, c: SoiColors.gold, em: .16))),
          const SizedBox(height: 8),
          _rise(
            150,
            Text(
              title,
              textAlign: TextAlign.center,
              style: cita(30, h: 1.12, c: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          _rise(
            300,
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 290),
              child: Text(
                h.$3,
                textAlign: TextAlign.center,
                style: jakarta(14.5, h: 1.55, c: Colors.white.withValues(alpha: .8)),
              ),
            ),
          ),
        ],
      );
    }
    // the sign-in page is one full card (its buttons sit on the photo); the tour pages show the photo as a
    // framed card in the middle of the screen, with their words underneath on the dark page
    if (sign) {
      return Padding(
        padding: EdgeInsets.fromLTRB(12, top + 14, 12, bottom + 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Photo(PhotoPicker().path(sign ? 'welcome-sign' : 'welcome$k'), cacheWidth: 1100),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: sign
                        ? const [Color(0x8C0A1C25), Color(0x590A1C25), Color(0xC70A1C25), Color(0xF00A1C25)]
                        : const [Color(0x730A1C25), Color(0x4D0A1C25), Color(0x800A1C25), Color(0xB30A1C25)],
                    stops: const [0, .35, .7, 1],
                  ),
                ),
              ),
              if (sign)
                Column(
                  children: [
                    Expanded(child: Center(child: art)),
                    if (txt != null) Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 30), child: txt),
                  ],
                )
              else
                Center(child: art),
            ],
          ),
        ),
      );
    }
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Photo(PhotoPicker().path(sign ? 'welcome-sign' : 'welcome$k'), cacheWidth: 1100),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: sign
                    ? const [Color(0x8C0A1C25), Color(0x590A1C25), Color(0xC70A1C25), Color(0xF00A1C25)]
                    : const [Color(0x730A1C25), Color(0x4D0A1C25), Color(0x800A1C25), Color(0xB30A1C25)],
                stops: const [0, .35, .7, 1],
              ),
            ),
          ),
          if (sign)
            Column(
              children: [
                Expanded(child: Center(child: art)),
                if (txt != null) Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 30), child: txt),
              ],
            )
          else
            Center(child: art),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(20, top + 34, 20, bottom + 108),
      child: LayoutBuilder(
        builder: (context, box) {
          final h = math.min(box.maxHeight * (txt == null ? .78 : .6), box.maxWidth * 1.3);
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: h, width: double.infinity, child: card),
              if (txt != null)
                Flexible(
                  child: Padding(padding: const EdgeInsets.fromLTRB(6, 26, 6, 0), child: txt),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _sign(String kind) async {
    _timer?.cancel();
    if (await startSignIn(context, kind) && mounted) _done();
  }

  Widget _logo({required bool big}) {
    final dove = big ? 82.0 : 64.0, mark = big ? 116.0 : 92.0;
    return AnimatedBuilder(
      animation: _in,
      builder: (_, _) {
        final d = Curves.easeOutCubic.transform(_t(100, 1400));
        final line = big ? Curves.easeOut.transform(_t(900, 900)) : 1.0;
        final m = Curves.easeOutCubic.transform(_t(1100, 900));
        final tag = _t(1600, 800);
        final type = _t(2000, 1400);
        final row = Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Opacity(
              opacity: big ? d : 1,
              child: Transform.translate(
                offset: Offset(big ? -14 * (1 - d) : 0, big ? 10 * (1 - d) : 0),
                child: Image.asset('assets/brand/Peogen-logo.png', width: dove, filterQuality: FilterQuality.medium),
              ),
            ),
            SizedBox(width: big ? 16 : 14),
            Container(
              width: 1.5,
              height: (big ? 70 : 56) * line,
              decoration: BoxDecoration(
                gradient: big
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00D4CC73), SoiColors.gold, Color(0x00D4CC73)],
                      )
                    : null,
                color: big ? null : Colors.white.withValues(alpha: .35),
              ),
            ),
            SizedBox(width: big ? 16 : 14),
            Opacity(
              opacity: big ? m : 1,
              child: Transform.translate(
                offset: Offset(0, big ? 18 * (1 - m) : 0),
                child: SvgPicture.asset('assets/brand/soi-mark-white.svg', width: mark, semanticsLabel: 'Spirit of Islam'),
              ),
            ),
          ],
        );
        if (!big) return row;
        // "Read · Listen · Reflect" types itself out
        const words = 'Read · Listen · Reflect';
        final shown = words.substring(0, (words.length * type).round());
        return SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              row,
              const SizedBox(height: 18),
              Opacity(
                opacity: tag,
                child: Text(
                  'TOWARDS GLOBAL PEACE & SPIRITUAL LIVING',
                  textAlign: TextAlign.center,
                  style: jakarta(11, h: 1.6, ls: 2.2, c: SoiColors.cream),
                ),
              ),
              const SizedBox(height: 14),
              Semantics(
                label: words,
                child: ExcludeSemantics(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        words,
                        style: jakarta(15, w: FontWeight.w700, ls: .6, c: Colors.transparent),
                      ),
                      Positioned(
                        left: 0,
                        child: Text(
                          shown,
                          style: jakarta(15, w: FontWeight.w700, ls: .6, c: SoiColors.gold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _cover(String slug, double w) => Container(
    width: w,
    height: w * 850 / 600,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(6),
      color: SoiColors.tealDark,
      boxShadow: const [BoxShadow(color: Color(0xB3000000), blurRadius: 40, offset: Offset(0, 22), spreadRadius: -16)],
    ),
    clipBehavior: Clip.antiAlias,
    child: Image.asset('assets/covers/$slug.webp', fit: BoxFit.cover, cacheWidth: (w * 3).round(), errorBuilder: (_, _, _) => const SizedBox()),
  );

  Widget _stack() => AnimatedBuilder(
    animation: _in,
    builder: (_, _) {
      final f = Curves.easeOutCubic.transform(_t(300, 1000));
      final r = Curves.easeOutCubic.transform(_t(0, 800));
      Widget fan(int k, double dir) => Transform.translate(
        offset: Offset(52 * dir * f, 0),
        child: Transform.rotate(
          angle: 12 * dir * f * math.pi / 180,
          child: Transform.scale(scale: 1 - .1 * f, child: _cover(_covers[k], 130)),
        ),
      );
      return SizedBox(
        width: 210,
        height: 250,
        child: Stack(
          alignment: Alignment.center,
          children: [
            fan(0, -1),
            fan(1, 1),
            Opacity(
              opacity: r,
              child: Transform.translate(offset: Offset(0, 18 * (1 - r)), child: _cover(_covers[2], 130)),
            ),
          ],
        ),
      );
    },
  );

  Widget _listen() => _rise(
    0,
    Transform.rotate(
      angle: -3 * math.pi / 180,
      child: Container(
        width: 190,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 46, offset: Offset(0, 26), spreadRadius: -18)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _cover(_covers[2], 72),
            const SizedBox(height: 10),
            Text('The Superior Solution', style: cita(16, c: SoiColors.tealDark)),
            const SizedBox(height: 10),
            const _Wave(15),
            const SizedBox(height: 10),
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(color: SoiColors.gold, shape: BoxShape.circle),
              child: const Center(child: SoiIcon(SoiIcons.pause, size: 20, color: SoiColors.tealDark, filled: true)),
            ),
          ],
        ),
      ),
    ),
    ms: 900,
    dy: 30,
  );

  Widget _quotes(Content content) {
    final short = content.quotes.where((q) => q.text.length < 60 && q.text.length > 25 && q.hadith.isEmpty).toList();
    var a = 'A mistake turns into a virtue when it gives rise to humility within a person.', b = '';
    if (short.length >= 2) {
      final k = DateTime.now().millisecondsSinceEpoch ~/ 864e5 % short.length;
      a = short[k].text;
      b = short[(k + 7) % short.length].text;
    }
    Widget card(String t, {required bool gold, String? small}) => Container(
      width: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: gold ? SoiColors.gold : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 40, offset: Offset(0, 22), spreadRadius: -18)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SoiIcon(SoiIcons.quoteMark, size: 26, stroke: 2, color: gold ? SoiColors.tealDark : SoiColors.crimson),
          const SizedBox(height: 4),
          Text(t, style: cita(16, h: 1.3, c: SoiColors.tealDark)),
          if (small != null) ...[
            const SizedBox(height: 8),
            Text(
              small,
              style: jakarta(10.5, w: FontWeight.w700, c: SoiColors.tealDark),
            ),
          ],
        ],
      ),
    );
    return SizedBox(
      width: 250,
      height: 250,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 4,
            child: _rise(
              0,
              Transform.rotate(
                angle: -4 * math.pi / 180,
                child: card(a, gold: false, small: 'Share as a picture ›'),
              ),
              ms: 900,
              dy: 30,
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: _rise(350, Transform.rotate(angle: 4 * math.pi / 180, child: card(b, gold: true)), ms: 900, dy: 30),
          ),
        ],
      ),
    );
  }

  Widget _grow() => AnimatedBuilder(
    animation: _in,
    builder: (_, _) {
      final r = Curves.easeOutCubic.transform(_t(300, 2000));
      final g = Curves.easeOutCubic.transform(_t(1400, 700));
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 170,
            height: 170,
            child: CustomPaint(
              painter: _RingPaint(.72 * r),
              child: Center(
                child: Text('72%', style: cita(38, c: Colors.white)),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Opacity(
            opacity: g,
            child: Transform.translate(
              offset: Offset(0, 18 * (1 - g)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(99)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SoiIcon(SoiIcons.gem, size: 18, color: SoiColors.gold, stroke: 1.9),
                    const SizedBox(width: 8),
                    Text(
                      '+40 gems this week',
                      style: jakarta(13, w: FontWeight.w700, c: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _RingPaint extends CustomPainter {
  _RingPaint(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 50 / 120;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 11 / 120
      ..color = Colors.white.withValues(alpha: .18);
    canvas.drawCircle(c, r, p);
    p
      ..color = SoiColors.gold
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2, 2 * math.pi * v, false, p);
  }

  @override
  bool shouldRepaint(_RingPaint o) => o.v != v;
}

/// the gold sound wave on the Listen card
class _Wave extends StatefulWidget {
  const _Wave(this.n);
  final int n;

  @override
  State<_Wave> createState() => _WaveState();
}

class _WaveState extends State<_Wave> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 32,
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var k = 0; k < widget.n; k++) ...[
            if (k > 0) const SizedBox(width: 3),
            Builder(
              builder: (_) {
                final h = 6 + (22 * (math.sin(k * 1.9) * math.cos(k * .7)).abs()).roundToDouble();
                final ph = (_c.value + (k % 5) * .12 / 1.1) % 1;
                final s = .55 + .45 * (.5 + .5 * math.cos(ph * 2 * math.pi));
                return Container(
                  width: 3.5,
                  height: h * s,
                  decoration: BoxDecoration(color: SoiColors.gold, borderRadius: BorderRadius.circular(3)),
                );
              },
            ),
          ],
        ],
      ),
    ),
  );
}
