/// The article text, drawn from the issue JSON with the website's styles (site/assets/css/issue.css):
/// drop cap, quotes, thoughts, verses, notes, people, lists and links. Every sentence that is read aloud
/// can be lit up while the voice reads it, and tapping it moves the voice there.
library;

import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../data/issue.dart';
import '../../util/photos.dart';
import '../widgets/common.dart';

const _ink = Color(0xFF2A3A40);
const _muted = Color(0xFF5E6E74);
const _lit = Color(0x80D4CC73); // gold at 50%, behind the sentence being read
const _litInk = Color(0xFF12323E);

/// Where each sentence of one article is drawn, so the page can scroll to it.
class SentenceIndex {
  final Map<_SentenceTextState, (int, int)> _parts = {};

  void _add(_SentenceTextState s, int lo, int hi) => _parts[s] = (lo, hi);
  void _remove(_SentenceTextState s) => _parts.remove(s);

  /// the render box that holds sentence [s] and the sentence's rectangle inside it
  (RenderBox, Rect)? find(int s) {
    for (final e in _parts.entries) {
      if (s < e.value.$1 || s > e.value.$2) continue;
      final r = e.key.rectOf(s);
      if (r != null) return r;
    }
    return null;
  }
}

/// The article body. [sentence] is the voice's place when this article is the one playing (null otherwise).
class Reader extends StatelessWidget {
  const Reader({super.key, required this.article, required this.index, this.sentence, this.onSentence});

  final Article article;
  final SentenceIndex index;
  final ValueListenable<int>? sentence;
  final ValueChanged<int>? onSentence;

  @override
  Widget build(BuildContext context) {
    final ctx = _Ctx(index, sentence, onSentence, ReaderScale.of(context));
    final blocks = article.blocks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (var i = 0; i < blocks.length; i++) _block(ctx, blocks[i], first: i == 0, last: i == blocks.length - 1)],
    );
  }
}

class _Ctx {
  const _Ctx(this.index, this.sentence, this.onSentence, this.scaler);
  final SentenceIndex index;
  final ValueListenable<int>? sentence;
  final ValueChanged<int>? onSentence;
  final TextScaler scaler;
}

/// body text: Plus Jakarta Sans 16/1.85
final _body = jakarta(16, h: 1.85, c: _ink);

Widget _gap(Widget child, {double top = 0, double bottom = 19.2}) => Padding(
  padding: EdgeInsets.only(top: top, bottom: bottom),
  child: child,
);

Widget _text(_Ctx c, Block b, TextStyle style, {TextAlign align = TextAlign.start}) => _SentenceText(runs: b.runs, style: style, align: align, ctx: c);

Widget _block(_Ctx c, Block b, {bool first = false, bool last = false, TextStyle? tone}) {
  switch (b.kind) {
    case 'first':
      return _gap(_DropCap(runs: b.runs, ctx: c));
    case 'lead':
      return _gap(_text(c, b, jakarta(17.5, w: FontWeight.w500, h: 1.7, c: SoiColors.teal)));
    case 'fn':
      return _gap(_text(c, b, jakarta(13, h: 1.6, c: _muted)), bottom: 12);
    case 'byline':
      return _gap(
        _text(
          c,
          b,
          cita(17.6, h: 1.4, c: SoiColors.teal, style: FontStyle.italic),
          align: TextAlign.right,
        ),
        top: 4,
      );
    case 'bismillah':
      return _gap(
        _text(
          c,
          b,
          cita(18.4, h: 1.5, c: SoiColors.teal, style: FontStyle.italic),
          align: TextAlign.center,
        ),
      );
    case 'contact':
      return _gap(_text(c, b, jakarta(13.6, h: 1.6, c: _muted), align: TextAlign.right));
    case 'h':
      return _gap(
        _text(c, b, cita(20, w: FontWeight.w700, h: 1.3, c: SoiColors.teal)),
        top: first ? 0 : 13,
        bottom: 11,
      );
    case 'qh':
      return _gap(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 9, right: 12),
              child: Transform.rotate(angle: .785, child: Container(width: 8, height: 8, color: SoiColors.gold)),
            ),
            Expanded(
              child: _text(c, b, cita(20, w: FontWeight.w700, h: 1.3, c: SoiColors.teal)),
            ),
          ],
        ),
        top: first ? 0 : 13,
        bottom: 11,
      );
    case 'h4':
      return _gap(_text(c, b, cita(17.6, w: FontWeight.w700, h: 1.3, c: SoiColors.tealDark)), bottom: 10);
    case 'links':
      return _gap(_Links(b.runs), bottom: 14);
    case 'end':
      return const _EndMark();
    case 'img':
      return _gap(_Img(b));
    case 'li':
      return _gap(_text(c, b, jakarta(16, h: 1.75, c: _ink)), bottom: 8);
    case 'quote':
      return _gap(
        Container(
          padding: const EdgeInsets.only(left: 22),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: SoiColors.gold, width: 3)),
          ),
          child: _kids(c, b, cita(22, h: 1.4, c: SoiColors.teal, style: FontStyle.italic), gap: 10),
        ),
        top: 6,
        bottom: 26,
      );
    case 'thought':
      return _gap(
        _Thought(
          child: _kids(c, b, cita(24, h: 1.32, c: SoiColors.teal), gap: 10, align: TextAlign.center),
        ),
        top: 8,
        bottom: 30,
      );
    case 'ayah':
      return _gap(
        Container(
          padding: const EdgeInsets.fromLTRB(21, 18, 18, 18),
          decoration: BoxDecoration(
            color: SoiColors.teal.withValues(alpha: .05),
            border: const Border(left: BorderSide(color: SoiColors.gold, width: 3)),
          ),
          child: _kids(c, b, cita(19.5, h: 1.6, c: SoiColors.teal), gap: 8),
        ),
        top: 4,
        bottom: 26,
      );
    case 'note':
      return _gap(
        Container(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
          decoration: BoxDecoration(color: SoiColors.gold.withValues(alpha: .22), borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (b.label.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(b.label.toUpperCase(), style: kicker(10.5, c: SoiColors.teal, em: .16)),
                ),
              _kids(c, b, jakarta(15, h: 1.75, c: _ink), gap: 12),
            ],
          ),
        ),
        top: 4,
        bottom: 26,
      );
    case 'intro':
      return _gap(
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 18, 4),
          decoration: BoxDecoration(
            color: SoiColors.gold.withValues(alpha: .16),
            border: const Border(left: BorderSide(color: SoiColors.gold, width: 3)),
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(14)),
          ),
          child: _kids(c, b, null),
        ),
        bottom: 24,
      );
    case 'news':
      return _gap(
        Container(
          padding: const EdgeInsets.only(bottom: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFD7D8CA))),
          ),
          child: _kids(c, b, null),
        ),
        bottom: 22,
      );
    case 'book':
      return _gap(
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
          decoration: BoxDecoration(
            color: SoiColors.paper,
            border: Border.all(color: SoiColors.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: _kids(c, b, null),
        ),
        bottom: 12,
      );
    case 'list':
      return _gap(_List(block: b, ctx: c), bottom: 12);
    case 'person':
      return _gap(_Person(block: b, ctx: c), top: 6, bottom: 26);
    case 'sign':
    case 'books':
      return _kids(c, b, null);
    case 'box':
      return _gap(
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
          decoration: BoxDecoration(
            border: Border.all(color: SoiColors.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: _kids(c, b, null),
        ),
      );
    default: // p, firstq and anything new
      if (b.isBox) return _kids(c, b, tone);
      return _gap(_text(c, b, tone ?? _body), bottom: tone != null ? 10 : 19.2);
  }
}

/// the blocks inside a box; [tone] restyles plain paragraphs (a quote's lines are italic Cita, and so on)
Widget _kids(_Ctx c, Block b, TextStyle? tone, {double gap = 19.2, TextAlign align = TextAlign.start}) {
  final kids = b.kids;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < kids.length; i++)
        if (tone != null && (kids[i].kind == 'p' || kids[i].kind == 'firstq'))
          Padding(
            padding: EdgeInsets.only(bottom: i == kids.length - 1 ? 0 : gap),
            child: _SentenceText(runs: kids[i].runs, style: tone, align: align, ctx: c),
          )
        else
          _block(c, kids[i], first: i == 0, last: i == kids.length - 1, tone: tone),
    ],
  );
}

// --------------------------------------------------------------------------- text with sentences

class _Seg {
  const _Seg(this.start, this.end, this.run, this.base);
  final int start, end; // this piece, as offsets into the whole text
  final Run run;
  final int base; // where [run] starts in the whole text

  String get text => run.text.substring(start - base, end - base);
}

List<_Seg> _segs(List<Run> runs) {
  final out = <_Seg>[];
  var at = 0;
  for (final r in runs) {
    out.add(_Seg(at, at + r.text.length, r, at));
    at += r.text.length;
  }
  return out;
}

TextStyle _runStyle(TextStyle base, Run r) {
  var s = base;
  if (r.bold) s = s.copyWith(fontWeight: FontWeight.w700);
  if (r.italic) s = s.copyWith(fontStyle: FontStyle.italic);
  if (r.ref) s = s.copyWith(fontSize: (base.fontSize ?? 16) * .82, fontWeight: FontWeight.w700, color: SoiColors.teal);
  if (r.link) s = s.copyWith(color: SoiColors.teal, decoration: TextDecoration.underline, decorationColor: SoiColors.gold, decorationThickness: 1.6);
  return s;
}

/// One line of text (or a slice of it, [from] to [to]) whose sentences can be lit and tapped.
class _SentenceText extends StatefulWidget {
  const _SentenceText({required this.runs, required this.style, required this.ctx, this.align = TextAlign.start, this.from = 0, this.to});

  final List<Run> runs;
  final TextStyle style;
  final _Ctx ctx;
  final TextAlign align;
  final int from;
  final int? to;

  @override
  State<_SentenceText> createState() => _SentenceTextState();
}

class _SentenceTextState extends State<_SentenceText> {
  final _key = GlobalKey();
  late List<_Seg> _all;
  late List<_Seg> _mine; // the pieces inside [from, to)
  int _lo = -1, _hi = -1, _now = -1;
  ValueListenable<int>? _src;

  int get _to => widget.to ?? (_all.isEmpty ? 0 : _all.last.end);

  @override
  void initState() {
    super.initState();
    _setup();
  }

  @override
  void didUpdateWidget(_SentenceText old) {
    super.didUpdateWidget(old);
    if (old.runs != widget.runs ||
        old.from != widget.from ||
        old.to != widget.to ||
        old.ctx.sentence != widget.ctx.sentence ||
        old.ctx.index != widget.ctx.index) {
      old.ctx.index._remove(this);
      _src?.removeListener(_onSentence);
      _setup();
    }
  }

  void _setup() {
    _all = _segs(widget.runs);
    final to = _to;
    _mine = [
      for (final g in _all)
        if (g.end > widget.from && g.start < to) _Seg(g.start < widget.from ? widget.from : g.start, g.end > to ? to : g.end, g.run, g.base),
    ];
    _lo = -1;
    _hi = -1;
    for (final g in _mine) {
      if (g.run.s < 0) continue;
      if (_lo < 0 || g.run.s < _lo) _lo = g.run.s;
      if (g.run.s > _hi) _hi = g.run.s;
    }
    if (_lo >= 0) widget.ctx.index._add(this, _lo, _hi);
    _src = widget.ctx.sentence;
    _src?.addListener(_onSentence);
    _now = _src?.value ?? -1;
  }

  void _onSentence() {
    final n = _src?.value ?? -1;
    final was = _now >= _lo && _now <= _hi, will = n >= _lo && n <= _hi;
    _now = n;
    if ((was || will) && mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.ctx.index._remove(this);
    _src?.removeListener(_onSentence);
    super.dispose();
  }

  RenderParagraph? get _para => _key.currentContext?.findRenderObject() as RenderParagraph?;

  /// sentence [s]'s rectangle inside this text, for scrolling to it
  (RenderBox, Rect)? rectOf(int s) {
    final p = _para;
    if (p == null || !p.hasSize) return null;
    Rect? r;
    for (final g in _mine) {
      if (g.run.s != s) continue;
      for (final b in p.getBoxesForSelection(TextSelection(baseOffset: g.start - widget.from, extentOffset: g.end - widget.from))) {
        r = r == null ? b.toRect() : r.expandToInclude(b.toRect());
      }
    }
    return r == null ? null : (p, r);
  }

  void _tap(TapUpDetails d) {
    final p = _para;
    if (p == null) return;
    final at = p.getPositionForOffset(d.localPosition).offset + widget.from;
    for (final g in _mine) {
      if (at < g.start || at >= g.end) continue;
      if (g.run.link && g.run.href.isNotEmpty) {
        Nav.link(g.run.href);
      } else if (g.run.s >= 0) {
        widget.ctx.onSentence?.call(g.run.s);
      }
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lit = _src != null && _now >= 0 && _now >= _lo && _now <= _hi ? _now : -1;
    final spans = <InlineSpan>[];
    for (final g in _mine) {
      var st = _runStyle(widget.style, g.run);
      if (lit >= 0 && g.run.s == lit) st = st.copyWith(color: _litInk);
      spans.add(TextSpan(text: g.text, style: st));
    }
    final text = RichText(
      key: _key,
      textAlign: widget.align,
      textScaler: widget.ctx.scaler,
      text: TextSpan(style: widget.style, children: spans),
    );
    final hasTap = widget.ctx.onSentence != null || _mine.any((g) => g.run.link);
    final painted = CustomPaint(painter: lit >= 0 ? _Lit(this, lit) : null, child: text);
    return hasTap ? GestureDetector(behavior: HitTestBehavior.translucent, onTapUp: _tap, child: painted) : painted;
  }
}

/// the soft gold marker behind the sentence being read
class _Lit extends CustomPainter {
  _Lit(this.owner, this.s);
  final _SentenceTextState owner;
  final int s;

  @override
  void paint(Canvas canvas, Size size) {
    final p = owner._para;
    if (p == null || !p.hasSize) return;
    final paint = Paint()..color = _lit;
    for (final g in owner._mine) {
      if (g.run.s != s) continue;
      for (final b in p.getBoxesForSelection(
        TextSelection(baseOffset: g.start - owner.widget.from, extentOffset: g.end - owner.widget.from),
        boxHeightStyle: BoxHeightStyle.includeLineSpacingMiddle,
      )) {
        final r = b.toRect();
        // the line box is 1.85 high; keep the marker around the letters
        final h = (owner.widget.style.fontSize ?? 16) * 1.5;
        final mid = r.center.dy;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left - 2, mid - h / 2, r.right + 2, mid + h / 2), const Radius.circular(4)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Lit old) => old.s != s || old.owner != owner;
}

// --------------------------------------------------------------------------- the drop cap

/// The first paragraph: a large teal Cita letter beside the first two lines.
class _DropCap extends StatelessWidget {
  const _DropCap({required this.runs, required this.ctx});
  final List<Run> runs;
  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final whole = runs.map((r) => r.text).join();
    final trimmed = whole.trimLeft();
    if (trimmed.isEmpty) return const SizedBox.shrink();
    final lead = whole.length - trimmed.length;
    final letter = trimmed.substring(0, 1);
    if (!RegExp(r'[A-Za-z]').hasMatch(letter)) return _SentenceText(runs: runs, style: _body, ctx: ctx);
    final capStyle = cita(62.4, w: FontWeight.w700, h: 1, c: SoiColors.teal);
    return LayoutBuilder(
      builder: (context, box) {
        final cap = TextPainter(
          text: TextSpan(text: letter, style: capStyle),
          textDirection: TextDirection.ltr,
          textScaler: ctx.scaler,
        )..layout();
        final capW = cap.width + 10;
        final narrow = box.maxWidth - capW;
        final from = lead + 1;
        final segs = _segs(runs);
        final spans = <InlineSpan>[
          for (final g in segs)
            if (g.end > from) TextSpan(text: g.run.text.substring(g.start < from ? from - g.start : 0), style: _runStyle(_body, g.run)),
        ];
        final tp = TextPainter(
          text: TextSpan(style: _body, children: spans),
          textDirection: TextDirection.ltr,
          textScaler: ctx.scaler,
        )..layout(maxWidth: narrow);
        final lines = tp.computeLineMetrics();
        final lineH = lines.isEmpty ? 29.6 : lines.first.height;
        final beside = (cap.height / lineH).round().clamp(2, 3);
        var split = whole.length;
        if (lines.length > beside) {
          final l = lines[beside];
          split = tp.getPositionForOffset(Offset(1, l.baseline - l.ascent + 1)).offset + from;
        }
        cap.dispose();
        tp.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: capW,
                  height: lineH * beside,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(letter, style: capStyle, textScaler: ctx.scaler),
                  ),
                ),
                Expanded(
                  child: _SentenceText(runs: runs, style: _body, ctx: ctx, from: from, to: split),
                ),
              ],
            ),
            if (split < whole.length) _SentenceText(runs: runs, style: _body, ctx: ctx, from: split),
          ],
        );
      },
    );
  }
}

// --------------------------------------------------------------------------- boxes

/// A thought: gold rules above and below with a small diamond in the middle of each.
class _Thought extends StatelessWidget {
  const _Thought({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget rule() => SizedBox(
      height: 12,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(height: 1, color: SoiColors.gold),
          Container(
            width: 22,
            color: Colors.white,
            alignment: Alignment.center,
            child: Transform.rotate(angle: .785, child: Container(width: 8, height: 8, color: SoiColors.gold)),
          ),
        ],
      ),
    );
    return Column(
      children: [
        rule(),
        Padding(padding: const EdgeInsets.fromLTRB(8, 26, 8, 26), child: child),
        rule(),
      ],
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.block, required this.ctx});
  final Block block;
  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final items = block.kids;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 26,
                  child: Text(
                    block.ordered ? '${i + 1}.' : '•',
                    style: jakarta(16, w: FontWeight.w800, h: 1.75, c: SoiColors.teal),
                  ),
                ),
                Expanded(
                  child: _SentenceText(
                    runs: items[i].runs,
                    style: jakarta(16, h: 1.75, c: _ink),
                    ctx: ctx,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A person's words: round photo with a gold ring, the quote and who said it.
class _Person extends StatelessWidget {
  const _Person({required this.block, required this.ctx});
  final Block block;
  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 22),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: SoiColors.teal.withValues(alpha: .15))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (block.img.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: SoiColors.gold, width: 2),
                ),
                child: ClipOval(
                  child: Image.asset(
                    assetForWebPath(block.img),
                    fit: BoxFit.cover,
                    semanticLabel: block.alt,
                    errorBuilder: (_, _, _) => const ColoredBox(color: SoiColors.track),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          _SentenceText(
            runs: block.runs,
            style: cita(20, h: 1.45, c: SoiColors.teal, style: FontStyle.italic),
            ctx: ctx,
          ),
          if (block.by.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              block.by.toUpperCase(),
              style: jakarta(11.5, w: FontWeight.w700, c: _muted, ls: 1.15),
            ),
          ],
        ],
      ),
    );
  }
}

/// Link pills ("Download PDF", "Read on Kindle", an email address)
class _Links extends StatelessWidget {
  const _Links(this.runs);
  final List<Run> runs;

  @override
  Widget build(BuildContext context) {
    final links = runs.where((r) => r.text.trim().isNotEmpty).toList();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final r in links)
          GestureDetector(
            onTap: r.href.isEmpty ? null : () => Nav.link(r.href),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: SoiColors.teal, width: 1.5),
              ),
              child: Text(
                r.text.trim(),
                style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.teal),
              ),
            ),
          ),
      ],
    );
  }
}

class _Img extends StatelessWidget {
  const _Img(this.b);
  final Block b;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: Image.asset(assetForWebPath(b.img), fit: BoxFit.cover, semanticLabel: b.alt, errorBuilder: (_, _, _) => const SizedBox.shrink()),
  );
}

/// three small gold diamonds where an article ends
class _EndMark extends StatelessWidget {
  const _EndMark();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Transform.rotate(angle: .785, child: Container(width: 6, height: 6, color: SoiColors.gold)),
          ),
      ],
    ),
  );
}
