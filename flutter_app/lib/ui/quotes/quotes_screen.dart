/// Quotes (quotesPage() in experience.js): a stack of photo cards to swipe, a random button, search,
/// topic chips, Listen / Share / Save / Article, and the whole list underneath.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/config.dart';
import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../audio/engine.dart';
import '../../audio/listening_bar.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../util/photos.dart';
import '../home/quote_spot.dart' show shareQuote;
import '../widgets/common.dart';

const _bgTop = Color(0xFF2A6177);
const _bgMid = Color(0xFF173A48);
const _bgEnd = Color(0xFF10262F);

String _clean(String t) => t.replaceAll(RegExp(r'''^\s*["“”']+|["“”']+\s*$'''), '');

class QuotesScreen extends StatefulWidget {
  const QuotesScreen({super.key, this.start, this.now});

  /// open at this quote (from Search)
  final Quote? start;

  /// fixed day for screenshots
  final DateTime? now;

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  late final AnimationController _out = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  List<Quote> _all = const [];
  List<Quote> _list = const [];
  String _cat = '';
  String _q = '';
  int _at = 0;
  Quote? _readyFor;
  Timer? _readyTimer;
  int _shown = 20;
  double _dx = 0;
  int _dir = 0;
  int _spin = 0;

  @override
  void initState() {
    super.initState();
    final content = context.read<Content>();
    _all = content.quotes.where((q) => q.text.isNotEmpty && q.text.length < 420).toList();
    _apply();
    if (_list.isNotEmpty) {
      final s = widget.start;
      final i = s == null ? -1 : _list.indexWhere((q) => q.text == s.text);
      final day = (widget.now ?? DateTime.now()).millisecondsSinceEpoch ~/ 864e5;
      _at = i >= 0 ? i : day % _list.length;
    }
  }

  @override
  void dispose() {
    _readyTimer?.cancel();
    _out.dispose();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  /// the same photo for a quote everywhere on this page
  String _photo(Quote q, {bool small = false}) {
    final k = _all.indexOf(q);
    return natureAsset('n${((k + 7) % 49 + 1).toString().padLeft(2, '0')}', small: small);
  }

  void _apply({bool keepAt = false}) {
    final w = _q.toLowerCase().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
    _list = _all.where((q) {
      if (_cat.isNotEmpty && !q.topics.contains(_cat)) return false;
      if (w.isEmpty) return true;
      final h = '${q.text} ${q.articleTitle}'.toLowerCase();
      return w.every(h.contains);
    }).toList();
    if (!keepAt) _at = 0;
    _at = _list.isEmpty ? 0 : _at.clamp(0, _list.length - 1);
    _shown = 20;
  }

  void _stopClip() => context.read<AudioEngine>().stopClip();

  Future<void> _go(int dir) async {
    if (_list.isEmpty || _out.isAnimating) return;
    final store = context.read<Store>();
    if (!store.quotesSwiped) store.setQuotesSwiped();
    _dir = dir;
    await _out.forward(from: 0);
    if (!mounted) return;
    _stopClip();
    setState(() {
      _at = (_at + dir + _list.length) % _list.length;
      _dx = 0;
      _dir = 0;
    });
    _out.value = 0;
  }

  void _random() {
    if (_list.length < 2) return;
    final r = math.Random();
    var k = _at;
    while (k == _at) {
      k = r.nextInt(_list.length);
    }
    _stopClip();
    setState(() {
      _spin++;
      _at = k;
    });
  }

  void _open(Quote q) {
    _search.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _q = '';
      _apply();
      _at = math.max(0, _list.indexOf(q));
    });
    _scroll.animateTo(0, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
  }

  Future<void> _listen(Quote q) async {
    final e = context.read<AudioEngine>();
    final url = SoiConfig.abs(q.audio);
    try {
      await e.playClip('quote:${q.text.hashCode}', url, from: q.a0, to: q.a1);
    } catch (_) {
      if (mounted) toast(context, 'Audio needs internet');
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = context.watch<Content>();
    final store = context.watch<Store>();
    final mq = MediaQuery.of(context);
    final searching = _q.isNotEmpty;
    final cur = _list.isEmpty ? null : _list[_at];
    // get the recording of the quote on screen ready, once the reader stops on it, so Listen starts at once
    if (cur != null && cur.audio.isNotEmpty && !identical(cur, _readyFor)) {
      _readyFor = cur;
      _readyTimer?.cancel();
      _readyTimer = Timer(const Duration(milliseconds: 500), () {
        if (mounted) context.read<AudioEngine>().prepareClip(SoiConfig.abs(cur.audio), from: cur.a0);
      });
    }
    final cardW = math.min(mq.size.width * .82, 330.0);
    final cardH = math.min(mq.size.width * 1.12, 440.0);

    return Scaffold(
      backgroundColor: _bgMid,
      resizeToAvoidBottomInset: false,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(center: Alignment(0, -1), radius: 1.3, colors: [_bgTop, _bgMid, _bgEnd], stops: [0, .55, 1]),
        ),
        child: Stack(
          children: [
            CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(14, mq.padding.top + 12, 14, 12),
                    child: Row(
                      children: [
                        _GlassButton(icon: SoiIcons.chevLeft, label: 'Back', onTap: () => Navigator.of(context).maybePop()),
                        Expanded(
                          child: Column(
                            children: [
                              Semantics(
                                header: true,
                                child: Text('Quotes', style: cita(26, c: Colors.white)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Read · Listen · Reflect · Share',
                                style: jakarta(12, w: FontWeight.w600, c: SoiColors.gold, ls: .72),
                              ),
                            ],
                          ),
                        ),
                        _GlassButton(icon: SoiIcons.shuffle, label: 'A random quote', onTap: _random, turns: _spin.toDouble()),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _SearchField(
                    controller: _search,
                    hint: 'Search 1,700+ quotes',
                    onChanged: (v) => setState(() {
                      _q = v.trim();
                      _apply();
                    }),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
                      children: [
                        for (final t in ['', ...content.quoteTopics]) ...[
                          _Chip(
                            label: t.isEmpty ? 'All' : t,
                            on: _cat == t,
                            onTap: () => setState(() {
                              _cat = t;
                              _stopClip();
                              _apply();
                            }),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ),
                if (searching)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        _list.isEmpty
                            ? 'No quotes with “$_q”. Try one word, e.g. patience.'
                            : '${_list.length} quote${_list.length == 1 ? '' : 's'} with “$_q” · tap one to open it',
                        style: jakarta(13, w: FontWeight.w600, h: 1.4, c: Colors.white.withValues(alpha: .75)),
                      ),
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Center(
                        child: SizedBox(
                          width: cardW,
                          height: cardH,
                          child: _list.isEmpty
                              ? Container(
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .08), borderRadius: BorderRadius.circular(26)),
                                  child: Text(
                                    'No quotes match. Try another word.',
                                    textAlign: TextAlign.center,
                                    style: jakarta(14, c: Colors.white),
                                  ),
                                )
                              : AnimatedBuilder(
                                  animation: _out,
                                  builder: (context, _) => Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      for (final d in [2, 1])
                                        if (d < _list.length) _depthCard(_list[(_at + d) % _list.length], d - _out.value * (_dir != 0 ? 1 : 0)),
                                      _topCard(_list[_at], cardW),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _NavButton(icon: SoiIcons.chevLeft, label: 'Previous quote', onTap: () => _go(-1)),
                          SizedBox(
                            width: 112,
                            child: Text(
                              _list.isEmpty ? '' : '${fmtInt(_at + 1)} of ${fmtInt(_list.length)}',
                              textAlign: TextAlign.center,
                              style: jakarta(12.5, w: FontWeight.w700, c: Colors.white.withValues(alpha: .75)),
                            ),
                          ),
                          _NavButton(icon: SoiIcons.chevRight, label: 'Next quote', onTap: () => _go(1)),
                        ],
                      ),
                    ),
                  ),
                  if (!store.quotesSwiped)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const _Hand(),
                            const SizedBox(width: 8),
                            Text(
                              'Swipe the card for the next quote',
                              style: jakarta(12, w: FontWeight.w600, c: Colors.white.withValues(alpha: .6)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (cur != null)
                    SliverToBoxAdapter(
                      child: ValueListenableBuilder<String?>(
                        valueListenable: context.read<AudioEngine>().clip,
                        builder: (context, clip, _) {
                          final listening = clip == 'quote:${cur.text.hashCode}';
                          final saved = store.hasQuote(cur);
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (cur.audio.isNotEmpty)
                                  _Act(
                                    icon: listening ? SoiIcons.fStop : SoiIcons.headset,
                                    filled: listening,
                                    label: listening ? 'Stop' : 'Listen',
                                    on: listening,
                                    onTap: () => _listen(cur),
                                  ),
                                _Act(icon: SoiIcons.share, label: 'Share', onTap: () => shareQuote(context, cur, _photo(cur))),
                                _Act(
                                  icon: SoiIcons.qSaved,
                                  label: saved ? 'Saved' : 'Save',
                                  on: saved,
                                  onTap: () async {
                                    final s = await store.toggleQuote(cur);
                                    if (context.mounted) toast(context, s ? 'Quote saved' : 'Removed from saved');
                                  },
                                ),
                                _Act(
                                  icon: SoiIcons.bookOpen,
                                  label: 'Article',
                                  onTap: () {
                                    _stopClip();
                                    Nav.issue(context, cur.slug, article: cur.articleId);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 26, 16, 10),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(_cat.isEmpty ? 'All quotes' : _cat, style: cita(22, c: Colors.white)),
                            ),
                          ),
                          Text(
                            '${fmtInt(_list.length)} quote${_list.length == 1 ? '' : 's'}',
                            style: jakarta(12.5, w: FontWeight.w600, c: Colors.white.withValues(alpha: .6)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: math.min(_shown, _list.length),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _Row(quote: _list[i], photo: _photo(_list[i], small: true), onTap: () => _open(_list[i])),
                  ),
                ),
                if (_shown < _list.length)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Pressable(
                        label: 'Show more',
                        onTap: () => setState(() => _shown += 20),
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: SoiColors.gold, borderRadius: BorderRadius.circular(14)),
                          child: Text(
                            'Show more',
                            style: jakarta(14, w: FontWeight.w700, c: SoiColors.tealDark),
                          ),
                        ),
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: BarSpace(extra: 30)),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: mq.padding.top + 18,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [_bgTop.withValues(alpha: .96), _bgTop.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// a card behind the top one: lifted, smaller and turned a little ([d] slides to d-1 as the top card leaves)
  Widget _depthCard(Quote q, double d) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Opacity(
          opacity: (1 - d * .25).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, d * -14),
            child: Transform.rotate(
              angle: d * 2.5 * math.pi / 180,
              child: Transform.scale(
                scale: 1 - d * .05,
                child: _QuoteCard(quote: q, photo: _photo(q)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topCard(Quote q, double w) {
    final t = _out.value;
    final dx = _dir == 0 ? _dx : _dx + (_dir > 0 ? -1 : 1) * 1.3 * w * t;
    final angle = (_dir == 0 ? _dx / 20 : _dx / 20 + (_dir > 0 ? -18 : 18) * t) * math.pi / 180;
    return Positioned.fill(
      child: Opacity(
        opacity: _dir == 0 ? 1 : (1 - t),
        child: Semantics(
          label: _clean(q.text),
          hint: 'Swipe for the next quote',
          child: GestureDetector(
            onTap: () => _go(1),
            onHorizontalDragUpdate: (d) => setState(() => _dx += d.delta.dx),
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (_dx.abs() > 70 || v.abs() > 800) {
                _go((_dx != 0 ? _dx : v) < 0 ? 1 : -1);
              } else {
                setState(() => _dx = 0);
              }
            },
            child: Transform.translate(
              offset: Offset(dx, 0),
              child: Transform.rotate(
                angle: angle,
                child: _QuoteCard(quote: q, photo: _photo(q)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String fmtInt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, required this.photo});
  final Quote quote;
  final String photo;

  @override
  Widget build(BuildContext context) {
    final t = _clean(quote.text);
    final size = t.length > 220 ? 15.5 : (t.length > 130 ? 18.0 : 21.0);
    final veil = math.min(.72, .3 + t.length / 700);
    const shadow = [Shadow(color: Color(0x59000000), blurRadius: 12, offset: Offset(0, 1))];
    final tag = quote.topics.isEmpty ? '' : quote.topics.first.toLowerCase().replaceAll(RegExp('[^a-z]+'), '');
    return Container(
      decoration: BoxDecoration(
        color: SoiColors.teal,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [BoxShadow(color: Color(0xB3000000), blurRadius: 50, offset: Offset(0, 26), spreadRadius: -24)],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Photo(photo, cacheWidth: 1000),
          ColoredBox(color: Colors.black.withValues(alpha: veil)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SoiIcon(SoiIcons.quoteMark, size: 34, color: SoiColors.gold, stroke: 1.7),
                const SizedBox(height: 10),
                Text(
                  t,
                  style: cita(size, h: 1.32, c: Colors.white).copyWith(shadows: shadow),
                ),
                if (quote.hadith == 'saying') ...[
                  const SizedBox(height: 10),
                  Text(
                    '— Prophet Muhammad ﷺ${quote.ref.isNotEmpty ? ' (${quote.ref})' : ''}',
                    style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.gold).copyWith(shadows: shadow),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  '${quote.articleTitle} · ${quote.period}',
                  style: jakarta(11.5, c: Colors.white.withValues(alpha: .8)).copyWith(shadows: shadow),
                ),
                if (tag.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '#$tag',
                    style: jakarta(11.5, c: SoiColors.gold).copyWith(shadows: shadow),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.quote, required this.photo, required this.onTap});
  final Quote quote;
  final String photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    var t = _clean(quote.text);
    if (t.length > 170) t = '${t.substring(0, 165).replaceAll(RegExp(r'\s\S*$'), '')}…';
    return Pressable(
      label: t,
      scale: .985,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned.fill(child: Photo(photo, cacheWidth: 700)),
            Positioned.fill(
              child: ColoredBox(color: Colors.black.withValues(alpha: math.min(.75, .35 + t.length / 600))),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SoiIcon(SoiIcons.quoteMark, size: 22, color: SoiColors.gold, stroke: 1.7),
                  const SizedBox(height: 6),
                  Text(
                    t,
                    style: cita(16, h: 1.42, c: Colors.white).copyWith(
                      shadows: const [Shadow(color: Color(0x59000000), blurRadius: 8, offset: Offset(0, 1))],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    quote.articleTitle,
                    style: jakarta(11.5, w: FontWeight.w600, c: SoiColors.gold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.icon, required this.label, required this.onTap, this.turns = 0});
  final String icon, label;
  final VoidCallback onTap;
  final double turns;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .14),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: .25)),
        ),
        child: AnimatedRotation(
          turns: turns,
          duration: const Duration(milliseconds: 600),
          curve: const Cubic(.2, .7, .2, 1),
          child: SoiIcon(icon, size: 20, color: Colors.white, stroke: 2),
        ),
      ),
    );
  }
}

/// The search box on the dark pages (`.soi-q3-search`), with its clear button.
class _SearchField extends StatefulWidget {
  const _SearchField({required this.controller, required this.hint, required this.onChanged});
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  @override
  Widget build(BuildContext context) {
    final has = widget.controller.text.isNotEmpty;
    return Container(
      height: 50,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: .22)),
      ),
      child: Row(
        children: [
          const SoiIcon(SoiIcons.search, size: 20, color: SoiColors.gold, stroke: 2),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: widget.controller,
              onChanged: (v) {
                setState(() {});
                widget.onChanged(v);
              },
              textInputAction: TextInputAction.search,
              cursorColor: SoiColors.gold,
              style: jakarta(15, w: FontWeight.w500, c: Colors.white),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: jakarta(15, w: FontWeight.w500, c: Colors.white.withValues(alpha: .6)),
              ),
            ),
          ),
          if (has)
            Pressable(
              label: 'Clear',
              onTap: () {
                widget.controller.clear();
                setState(() {});
                widget.onChanged('');
              },
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: SoiColors.sheet, shape: BoxShape.circle),
                child: const SoiIcon(SoiIcons.close, size: 15, color: SoiColors.muted, stroke: 2),
              ),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: on,
      child: Pressable(
        label: label,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: on ? SoiColors.gold : Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(99)),
          child: Text(
            label,
            style: jakarta(12.5, w: FontWeight.w700, c: on ? SoiColors.tealDark : Colors.white),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.label, required this.onTap});
  final String icon, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), shape: BoxShape.circle),
        child: SoiIcon(icon, size: 18, color: Colors.white, stroke: 2),
      ),
    );
  }
}

class _Act extends StatelessWidget {
  const _Act({required this.icon, required this.label, required this.onTap, this.on = false, this.filled = false});
  final String icon, label;
  final VoidCallback onTap;
  final bool on, filled;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      onTap: onTap,
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? SoiColors.gold : Colors.white.withValues(alpha: .1),
                shape: BoxShape.circle,
                border: Border.all(color: on ? SoiColors.gold : Colors.white.withValues(alpha: .2)),
              ),
              child: SoiIcon(icon, size: 24, color: on ? SoiColors.tealDark : Colors.white, stroke: 1.8, filled: filled),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: jakarta(11.5, w: FontWeight.w700, c: Colors.white.withValues(alpha: .85)),
            ),
          ],
        ),
      ),
    );
  }
}

/// the little hand that nudges sideways under the cards until the first swipe
class _Hand extends StatefulWidget {
  const _Hand();

  @override
  State<_Hand> createState() => _HandState();
}

class _HandState extends State<_Hand> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.translate(offset: Offset(math.sin(_c.value * 2 * math.pi) * 5, 0), child: child),
      child: const SizedBox(
        width: 26,
        height: 26,
        child: Center(child: SoiIcon(SoiIcons.hand, size: 22, color: SoiColors.gold, stroke: 1.8)),
      ),
    );
  }
}
