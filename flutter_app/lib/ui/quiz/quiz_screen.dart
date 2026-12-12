/// The quiz on its own full page (`#soi-x-quiz` in app/src/experience.js): the dove greets you, then one question
/// per screen with a timer, a streak and gems, an answer bubble with the reason, and a result with confetti.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/config.dart';
import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../../data/issue.dart';
import '../../data/store.dart';
import '../widgets/common.dart';

const _line = Color(0xFFE3E0D3);
const _okBg = Color(0xFFE6F3EC), _okInk = Color(0xFF1E6B43);
const _noBg = Color(0xFFFDECEF), _noInk = Color(0xFFA31F35);

enum _Step { intro, ask, result }

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.slug, this.clock = true});

  final String slug;

  /// screenshots stop the timer so the picture stays still
  final bool clock;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with TickerProviderStateMixin {
  IssueData? _data;
  _Step _step = _Step.intro;
  int _at = 0, _score = 0, _streak = 0, _best = 0, _gems = 0;
  int? _picked, _chosen; // the option tapped, then the one checked (-1 when time ran out)
  final List<bool> _answers = [];
  double _left = 30;
  Timer? _tmr;
  DateTime _t0 = DateTime.now();
  final _scroll = ScrollController();
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));

  bool get _locked => _chosen != null;
  List<QuizQuestion> get _q => _data?.quiz ?? const [];
  int get _sec => _data?.quizSeconds ?? 30;

  @override
  void initState() {
    super.initState();
    final store = context.read<IssueStore>();
    final ready = store.ready[widget.slug];
    if (ready != null) {
      _data = ready;
    } else {
      store.load(widget.slug).then((d) {
        if (mounted) setState(() => _data = d);
      });
    }
  }

  @override
  void dispose() {
    _tmr?.cancel();
    _scroll.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _ask() {
    _tmr?.cancel();
    setState(() {
      _step = _Step.ask;
      _picked = null;
      _chosen = null;
      _left = _sec.toDouble();
    });
    _t0 = DateTime.now();
    if (!widget.clock) return;
    _tmr = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final left = math.max(0.0, _sec - DateTime.now().difference(_t0).inMilliseconds / 1000);
      setState(() => _left = left);
      if (left <= 0) _answer(-1);
    });
  }

  void _answer(int k) {
    if (_locked) return;
    _tmr?.cancel();
    final q = _q[_at];
    final ok = k == q.answer;
    setState(() {
      _chosen = k;
      _answers.add(ok);
      if (ok) {
        _score++;
        _streak++;
        _best = math.max(_best, _streak);
        _gems += 10 + (_streak % 3 == 0 ? 10 : 0);
      } else {
        _streak = 0;
      }
    });
    HapticFeedback.lightImpact();
    if (!ok && k >= 0) _shake.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 320), curve: Curves.easeOut);
    });
  }

  void _next() {
    if (_at < _q.length - 1) {
      _at++;
      _ask();
    } else {
      context.read<Store>().finishQuiz(widget.slug, _score, _gems);
      setState(() => _step = _Step.result);
    }
  }

  void _again() {
    _at = _score = _streak = _best = _gems = 0;
    _answers.clear();
    _ask();
  }

  void _go() {
    switch (_step) {
      case _Step.intro:
        _at = 0;
        _ask();
      case _Step.ask:
        if (!_locked) {
          if (_picked != null) _answer(_picked!);
        } else {
          _next();
        }
      case _Step.result:
        Navigator.of(context).pop();
    }
  }

  String get _title => _data?.period ?? context.read<Content>().issue(widget.slug)?.period ?? 'Spirit of Islam';

  int? get _num => _data?.number;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: SoiColors.sheet,
        body: _data == null
            ? const Center(child: CircularProgressIndicator(color: SoiColors.teal))
            : Column(
                children: [
                  SizedBox(height: mq.padding.top + 12),
                  _top(),
                  if (_step == _Step.ask) _stats(),
                  Expanded(
                    child: switch (_step) {
                      _Step.intro => _intro(),
                      _Step.ask => _question(),
                      _Step.result => _result(),
                    },
                  ),
                  _foot(mq.padding.bottom),
                ],
              ),
      ),
    );
  }

  // ---------------------------------------------------------------- parts

  Widget _top() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
    child: Row(
      children: [
        Pressable(
          label: 'Close quiz',
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: SoiColors.lineSoft, spreadRadius: 1)],
            ),
            child: const Center(child: SoiIcon(SoiIcons.close, size: 18, color: SoiColors.muted, stroke: 2)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _step == _Step.ask
              ? Row(
                  children: [
                    for (var k = 0; k < _q.length; k++) ...[
                      if (k > 0) const SizedBox(width: 4),
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          height: 7,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(7),
                            color: k < _answers.length
                                ? (_answers[k] ? SoiColors.green : SoiColors.crimson)
                                : k == _at
                                ? SoiColors.gold
                                : _line,
                          ),
                        ),
                      ),
                    ],
                  ],
                )
              : Text(
                  _step == _Step.intro ? 'Quiz · $_title' : 'Your result',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: cita(18, c: SoiColors.tealDark),
                ),
        ),
      ],
    ),
  );

  Widget _chip(String icon, Color tint, String t) => Container(
    height: 30,
    padding: const EdgeInsets.symmetric(horizontal: 11),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(99),
      boxShadow: const [BoxShadow(color: SoiColors.lineSoft, spreadRadius: 1)],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SoiIcon(icon, size: 15, color: tint, filled: true),
        const SizedBox(width: 5),
        Text(
          t,
          style: jakarta(12.5, w: FontWeight.w800, c: SoiColors.tealDark),
        ),
      ],
    ),
  );

  Widget _stats() {
    final low = _left <= 10;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Row(
        children: [
          Semantics(
            label: 'Streak $_streak',
            child: ExcludeSemantics(child: _chip(SoiIcons.flame, const Color(0xFFE8772E), '$_streak')),
          ),
          const SizedBox(width: 8),
          Semantics(
            label: '$_gems gems',
            child: ExcludeSemantics(child: _chip(SoiIcons.gemSolid, const Color(0xFF3B82C4), '$_gems')),
          ),
          const Spacer(),
          Semantics(
            label: '${_left.ceil()} seconds left',
            child: SizedBox(
              width: 36,
              height: 36,
              child: CustomPaint(
                painter: _Ring(_left / _sec, low ? SoiColors.crimson : SoiColors.teal, _line, 3.5),
                child: Center(
                  child: Text(
                    '${_left.ceil()}',
                    style: jakarta(12, w: FontWeight.w800, c: low ? SoiColors.crimson : SoiColors.tealDark),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${_at + 1} / ${_q.length}',
            style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _intro() {
    final best = context.read<Store>().quizBest(widget.slug);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      children: [
        _Bubble(
          delay: 0,
          child: _rich(['Assalamu alaikum! Here are ', '*${_q.length} short questions', ' from ${_num != null ? 'Issue $_num' : 'this issue'}.']),
        ),
        const SizedBox(height: 12),
        _Bubble(delay: 250, child: _rich(['You have $_sec seconds for each. A right answer earns ', '*10 gems', ', and three in a row add a bonus.'])),
        if (best != null) ...[
          const SizedBox(height: 12),
          _Bubble(delay: 500, child: _rich(['Your best so far: ', '*$best of ${_q.length}', '. Shall we try again?'])),
        ],
      ],
    );
  }

  /// plain text with `*bold` pieces
  Widget _rich(List<String> parts, {double size = 14.5, Color c = SoiColors.tealDark}) => Text.rich(
    TextSpan(
      children: [
        for (final p in parts)
          p.startsWith('*')
              ? TextSpan(
                  text: p.substring(1),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                )
              : TextSpan(text: p),
      ],
    ),
    style: jakarta(size, h: 1.5, c: c),
  );

  Widget _question() {
    final q = _q[_at];
    final ok = _chosen != null && _chosen == q.answer;
    final why = (_chosen ?? -1) >= 0 ? q.options[_chosen!].$2 : '';
    final reply = ok ? (q.rationale.isNotEmpty ? q.rationale : why) : [if (why.isNotEmpty) why, if (q.rationale.isNotEmpty) q.rationale].join(' ');
    final won = 10 + (_streak % 3 == 0 && ok ? 10 : 0);
    return ListView(
      key: ValueKey('q$_at'),
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      children: [
        _Bubble(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (q.article.isNotEmpty) ...[
                Text('FROM “${q.article.toUpperCase()}”', style: kicker(10.5, c: SoiColors.olive, em: .08)),
                const SizedBox(height: 4),
              ],
              Text(q.q, style: cita(19, h: 1.35, c: SoiColors.tealDark)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(left: 43),
          child: Column(
            children: [
              for (var k = 0; k < q.options.length; k++) ...[if (k > 0) const SizedBox(height: 9), _option(q, k)],
            ],
          ),
        ),
        if (_locked) ...[
          const SizedBox(height: 12),
          _Bubble(
            color: ok ? _okBg : _noBg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        ok
                            ? '${const ['Masha’Allah, right!', 'Well done!', 'Correct!'][_at % 3]} +$won'
                            : _chosen! < 0
                            ? 'Time is up.'
                            : 'Not quite.',
                        style: jakarta(14.5, w: FontWeight.w800, h: 1.5, c: SoiColors.tealDark),
                      ),
                    ),
                    if (ok) ...[
                      const SizedBox(width: 4),
                      const SoiIcon(SoiIcons.gemSolid, size: 15, color: Color(0xFF3B82C4), filled: true, semanticLabel: 'gems'),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                if (reply.isNotEmpty) Text(reply, style: jakarta(13.5, h: 1.5, c: SoiColors.tealDark)),
                if (q.link.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Pressable(
                    label: 'Read it in the article',
                    onTap: () {
                      final nav = Nav.key.currentContext ?? context;
                      Navigator.of(context).pop();
                      Nav.openArticle(nav, widget.slug, q.link);
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SoiIcon(SoiIcons.book, size: 18, color: SoiColors.teal, stroke: 2),
                        const SizedBox(width: 6),
                        Text(
                          'Read it in the article${q.page != null ? ' · page ${q.page}' : ''}',
                          style: jakarta(
                            12.5,
                            w: FontWeight.w700,
                            c: SoiColors.teal,
                          ).copyWith(decoration: TextDecoration.underline, decorationColor: SoiColors.teal),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _option(QuizQuestion q, int k) {
    final sel = !_locked && _picked == k;
    final isOk = _locked && k == q.answer;
    final isNo = _locked && k == _chosen && k != q.answer;
    final dim = _locked && !isOk && !isNo;
    final border = isOk
        ? SoiColors.green
        : isNo
        ? SoiColors.crimson
        : sel
        ? SoiColors.teal
        : _line;
    final bg = isOk
        ? _okBg
        : isNo
        ? _noBg
        : sel
        ? const Color(0xFFEEF3F4)
        : Colors.white;
    final ink = isOk
        ? _okInk
        : isNo
        ? _noInk
        : SoiColors.tealDark;
    final lBg = isOk
        ? SoiColors.green
        : isNo
        ? SoiColors.crimson
        : sel
        ? SoiColors.teal
        : SoiColors.sheet;
    Widget box = Opacity(
      opacity: dim ? .55 : 1,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            top: BorderSide(color: border, width: 2),
            left: BorderSide(color: border, width: 2),
            right: BorderSide(color: border, width: 2),
            bottom: BorderSide(color: border, width: 4),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: lBg, borderRadius: BorderRadius.circular(9)),
              child: Center(
                child: Text(
                  'ABCD'[k],
                  style: jakarta(12.5, w: FontWeight.w800, c: lBg == SoiColors.sheet ? SoiColors.tealDark : Colors.white),
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                q.options[k].$1,
                style: jakarta(14, w: FontWeight.w600, h: 1.35, c: ink),
              ),
            ),
            if (isOk) const SoiIcon(SoiIcons.check, size: 20, color: SoiColors.green, stroke: 3),
          ],
        ),
      ),
    );
    if (isNo) {
      box = AnimatedBuilder(
        animation: _shake,
        builder: (_, child) => Transform.translate(offset: Offset(math.sin(_shake.value * math.pi * 4) * 6 * (1 - _shake.value), 0), child: child),
        child: box,
      );
    }
    return Pressable(scale: .98, label: 'Option ${'ABCD'[k]}: ${q.options[k].$1}', onTap: _locked ? null : () => setState(() => _picked = k), child: box);
  }

  Widget _result() {
    final n = _q.length;
    final pct = n == 0 ? 0.0 : _score / n;
    final msg = pct >= .9
        ? 'Masha’Allah! Excellent.'
        : pct >= .6
        ? 'Very good, well done.'
        : pct >= .3
        ? 'A good start. Read again and try once more.'
        : 'Every reading teaches something. Try again.';
    return Stack(
      children: [
        if (widget.clock) const Positioned.fill(child: IgnorePointer(child: _Confetti())),
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 14, 0, 6),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: widget.clock ? 0 : pct, end: pct),
                  duration: const Duration(milliseconds: 1600),
                  curve: const Cubic(.2, .7, .2, 1),
                  builder: (_, v, _) => SizedBox(
                    width: 170,
                    height: 170,
                    child: CustomPaint(
                      painter: _Ring(v, SoiColors.gold, _line, 10, r: 52 / 120),
                      child: Center(
                        child: Semantics(
                          label: '$_score of $n',
                          child: ExcludeSemantics(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(text: '$_score'),
                                  TextSpan(
                                    text: '/$n',
                                    style: cita(20, c: SoiColors.muted),
                                  ),
                                ],
                              ),
                              style: cita(46, c: SoiColors.tealDark),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Bubble(
              child: _rich([
                '*$msg',
                '\nYou earned ',
                '*$_gems gems',
                if (_best >= 3) ...[' and your best run was ', '*$_best in a row'],
                '.',
              ]),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var k = 0; k < _answers.length; k++)
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: _answers[k] ? SoiColors.green : SoiColors.crimson),
                    child: Center(
                      child: Text(
                        '${k + 1}',
                        style: jakarta(12, w: FontWeight.w800, c: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _foot(double bottom) {
    final q = _step == _Step.ask ? _q[_at] : null;
    final ok = q != null && _chosen == q.answer;
    final disabled = _step == _Step.ask && !_locked && _picked == null;
    final label = switch (_step) {
      _Step.intro => 'Begin the quiz',
      _Step.ask => !_locked ? 'Check' : (_at < _q.length - 1 ? 'Continue' : 'See my result'),
      _Step.result => 'Back to the issue',
    };
    final (bg, shadow) = disabled
        ? (const Color(0xFFD9D6C9), const Color(0xFFC9C6B6))
        : _locked
        ? (ok ? (SoiColors.green, _okInk) : (SoiColors.crimson, _noInk))
        : (SoiColors.teal, SoiColors.tealDark);
    final go = Pressable(
      scale: .98,
      label: label,
      onTap: disabled ? null : _go,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 54,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 4))],
        ),
        child: Center(
          child: Text(
            label,
            style: jakarta(16, w: FontWeight.w800, c: disabled ? const Color(0xFF8A9499) : Colors.white),
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + bottom + 4),
      child: _step != _Step.result
          ? go
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _outline('Share my score', SoiIcons.share, _shareScore)),
                    const SizedBox(width: 8),
                    Expanded(child: _outline('Try again', null, _again)),
                  ],
                ),
                const SizedBox(height: 8),
                go,
              ],
            ),
    );
  }

  Widget _outline(String t, String? icon, VoidCallback onTap) => Pressable(
    scale: .98,
    label: t,
    onTap: onTap,
    child: Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SoiColors.teal, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[SoiIcon(icon, size: 18, color: SoiColors.teal, stroke: 2), const SizedBox(width: 7)],
          Text(
            t,
            style: jakarta(14, w: FontWeight.w700, c: SoiColors.teal),
          ),
        ],
      ),
    ),
  );

  void _shareScore() {
    SharePlus.instance.share(
      ShareParams(
        text:
            'I scored $_score of ${_q.length} in the Spirit of Islam quiz${_num != null ? ' (Issue $_num)' : ''}\n${SoiConfig.site}/issues/${widget.slug}/#soi-quiz',
      ),
    );
  }
}

/// a chat bubble from the dove
class _Bubble extends StatelessWidget {
  const _Bubble({required this.child, this.color = Colors.white, this.delay = 0});

  final Widget child;
  final Color color;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(color: SoiColors.teal, shape: BoxShape.circle),
          child: Center(child: Image.asset('assets/brand/Peogen-logo.png', width: 22, filterQuality: FilterQuality.medium)),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(5),
              ),
              boxShadow: const [BoxShadow(color: SoiColors.lineSoft, offset: Offset(0, 1))],
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.v, this.color, this.track, this.stroke, {this.r = 17 / 40});

  final double v, stroke, r;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final rad = size.width * r;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * size.width / (r == 17 / 40 ? 40 : 120)
      ..color = track;
    canvas.drawCircle(c, rad, p);
    p
      ..color = color
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCircle(center: c, radius: rad), -math.pi / 2, 2 * math.pi * v.clamp(0, 1), false, p);
  }

  @override
  bool shouldRepaint(_Ring o) => o.v != v || o.color != color;
}

/// a short shower of paper pieces over the result
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 5600))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => CustomPaint(painter: _ConfettiPaint(_c.value * 2)),
  );
}

class _ConfettiPaint extends CustomPainter {
  _ConfettiPaint(this.t);
  final double t;
  static const _colors = [SoiColors.gold, SoiColors.crimson, Color(0xFF7FA7B5), SoiColors.teal];

  @override
  void paint(Canvas canvas, Size size) {
    for (var k = 0; k < 18; k++) {
      final local = (t - (k % 6) * .25 / 2.8) % 1.0;
      if (t < (k % 6) * .25 / 2.8 || t >= 2) continue;
      final x = size.width * (k * 37 % 100) / 100;
      final y = -20 + (size.height + 40) * local;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(local * math.pi * 4 * (k.isEven ? 1 : -1));
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -7, 8, 14), const Radius.circular(2)),
        Paint()..color = _colors[k % 4].withValues(alpha: 1 - local * .6),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPaint o) => o.t != t;
}
