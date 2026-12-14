/// Search (search() in experience.js): one box for articles, issues, Quran verses and quotes.
/// Empty, it shows the four collections and a few words to try; a collection opens on its own.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../audio/listening_bar.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../util/photos.dart';
import '../quotes/quotes_screen.dart' show fmtInt;
import '../topics/topics_screen.dart' show RoundButton;
import '../widgets/common.dart';
import '../widgets/light_bar.dart';

enum Kind { articles, issues, quran, quotes }

const _names = {Kind.articles: 'Articles', Kind.issues: 'Issues', Kind.quran: 'Quran verses', Kind.quotes: 'Quotes'};
const _lines = {
  Kind.articles: 'Every article since 2013',
  Kind.issues: 'All magazine issues',
  Kind.quran: 'Verses quoted in the magazine',
  Kind.quotes: 'Wisdom to keep and share',
};

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.scope, this.query});

  /// open on one collection
  final Kind? scope;

  /// start with these words (screenshots)
  final String? query;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _field = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  Timer? _wait;
  List<QuranVerse>? _quran;
  Kind? _scope;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _scope = widget.scope;
    if (widget.query != null) {
      _field.text = widget.query!;
      _q = widget.query!.trim();
    }
    context.read<Content>().quran().then((v) {
      if (mounted) setState(() => _quran = v);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _wait?.cancel();
    _field.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _typed(String v) {
    setState(() {}); // the clear button
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 160), () {
      if (mounted) setState(() => _q = v.trim());
    });
  }

  void _set(String v) {
    _field.text = v;
    _field.selection = TextSelection.collapsed(offset: v.length);
    setState(() => _q = v.trim());
  }

  void _setScope(Kind? k) {
    setState(() => _scope = k);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _back() {
    if (_scope != null) {
      _setScope(null);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  // ---- finding ----
  static List<String> _words(String s) => s.toLowerCase().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
  static bool _has(String h, List<String> w) {
    final l = h.toLowerCase();
    return w.every(l.contains);
  }

  List<Object> _find(Content c, Kind k, List<String> w) {
    switch (k) {
      case Kind.articles:
        if (w.isEmpty) return c.articles.reversed.toList();
        return c.articles.where((a) => _has('${a.title} ${a.topics.join(' ')}', w)).toList().reversed.toList();
      case Kind.issues:
        if (w.isEmpty) return c.issues.reversed.toList();
        // "nov-dec 2015", "sept 2019", "issue 120": the start of each word is enough
        final qw = _q
            .toLowerCase()
            .replaceAll(RegExp('[-–—,./]'), ' ')
            .split(RegExp(r'\s+'))
            .where((x) => x.isNotEmpty)
            .map((x) => x == 'sept' ? 'sep' : x)
            .toList();
        return c.issues
            .where((x) {
              final hw = '${x.period} issue no ${x.number ?? ''} ${x.year}'.toLowerCase().replaceAll(RegExp('[-–—,]'), ' ').split(RegExp(r'\s+'));
              return qw.every((y) => hw.any((h) => h.startsWith(y)));
            })
            .toList()
            .reversed
            .toList();
      case Kind.quran:
        final v = _quran ?? const <QuranVerse>[];
        if (w.isEmpty) return v;
        final ref = RegExp(r'^(\d{1,3})\s*[:.]\s*(\d{1,3})?$').firstMatch(_q);
        return v.where((x) {
          if (ref != null) {
            final s = ref[1]!, a = ref[2];
            return a != null ? (x.ref == '$s:$a' || x.ref.startsWith('$s:$a-')) : x.ref.split(':').first == s;
          }
          return _has('${x.text} quran ${x.ref}', w);
        }).toList();
      case Kind.quotes:
        if (w.isEmpty) return c.quotes;
        return c.quotes.where((x) => _has('${x.text} ${x.articleTitle}', w)).toList();
    }
  }

  int _count(Content c, Kind k) => switch (k) {
    Kind.articles => c.articles.length,
    Kind.issues => c.issues.length,
    Kind.quran => _quran?.length ?? 0,
    Kind.quotes => c.quotes.length,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.watch<Content>();
    final mq = MediaQuery.of(context);
    final w = _words(_q);
    final home = w.isEmpty && _scope == null;
    final title = _scope == null ? 'Search' : _names[_scope]!;

    final body = <Widget>[];
    if (home) {
      body.add(_label('Showing all'));
      final fans = {
        Kind.articles: [3, 8, 14].map((n) => natureAsset('n${(n + 1).toString().padLeft(2, '0')}', small: true)).toList(),
        Kind.issues: c.issues.reversed.take(3).toList().reversed.map((x) => x.cover).toList(),
        Kind.quran: [20, 26, 31].map((n) => natureAsset('n${(n + 1).toString().padLeft(2, '0')}', small: true)).toList(),
        Kind.quotes: [40, 44, 47].map((n) => natureAsset('n${(n + 1).toString().padLeft(2, '0')}', small: true)).toList(),
      };
      for (final k in Kind.values) {
        body.add(_Collection(name: _names[k]!, line: _lines[k]!, count: k == Kind.issues ? null : _count(c, k), images: fans[k]!, onTap: () => _setScope(k)));
      }
      body.add(_label('Try'));
      final last = c.latest;
      body.add(
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in ['patience', 'gratitude', '41:34', 'peace of mind', ?last?.period, 'hereafter'])
              Pressable(
                label: 'Search $t',
                onTap: () => _set(t),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xFFDDE9EC), borderRadius: BorderRadius.circular(99)),
                  child: Text(
                    t,
                    style: jakarta(13, w: FontWeight.w700, c: SoiColors.teal),
                  ),
                ),
              ),
          ],
        ),
      );
    } else {
      var any = false;
      for (final k in _scope == null ? Kind.values : [_scope!]) {
        final r = _find(c, k, w);
        final lim = _scope == null ? 4 : 60;
        if (r.isEmpty && _scope == null) continue;
        any = true;
        body.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Semantics(
                  header: true,
                  child: Text(_names[k]!, style: cita(20, c: SoiColors.tealDark)),
                ),
                const SizedBox(width: 8),
                Text(
                  fmtInt(r.length),
                  style: jakarta(12, w: FontWeight.w700, c: const Color(0xFF8A9499)),
                ),
                const Spacer(),
                if (_scope == null && r.length > lim)
                  Pressable(
                    label: 'See all ${_names[k]}',
                    onTap: () => _setScope(k),
                    child: Text(
                      'See all',
                      style: jakarta(13, w: FontWeight.w700, c: SoiColors.teal).copyWith(decoration: TextDecoration.underline, decorationColor: SoiColors.teal),
                    ),
                  ),
              ],
            ),
          ),
        );
        if (r.isEmpty) body.add(_none('Nothing found.'));
        for (final x in r.take(lim)) {
          body.add(Padding(padding: const EdgeInsets.only(bottom: 8), child: _item(c, x)));
        }
      }
      if (!any) body.add(_none('Nothing found for “$_q”. Try fewer words.'));
    }

    return darkStatus(
      Scaffold(
        backgroundColor: SoiColors.sheet,
        resizeToAvoidBottomInset: false,
        body: PopScope(
          canPop: _scope == null,
          onPopInvokedWithResult: (did, _) {
            if (!did) _setScope(null);
          },
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(14, mq.padding.top + 12, 14, 10),
                child: Row(
                  children: [
                    RoundButton(icon: SoiIcons.chevLeft, label: _scope == null ? 'Close' : 'All results', onTap: _back),
                    Expanded(
                      child: Center(
                        child: Semantics(
                          header: true,
                          child: Text(title, style: cita(22, c: SoiColors.tealDark)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 42),
                  ],
                ),
              ),
              Container(
                height: 50,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: SoiColors.lineSoft),
                  boxShadow: const [BoxShadow(color: Color(0x8010262F), blurRadius: 20, offset: Offset(0, 8), spreadRadius: -16)],
                ),
                child: Row(
                  children: [
                    const SoiIcon(SoiIcons.search, size: 20, color: SoiColors.teal, stroke: 2),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _field,
                        focusNode: _focus,
                        autofocus: widget.scope == null && widget.query == null,
                        onChanged: _typed,
                        textInputAction: TextInputAction.search,
                        cursorColor: SoiColors.teal,
                        style: jakarta(15, w: FontWeight.w500, c: SoiColors.tealDark),
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          hintText: _scope == null ? 'Search articles, issues, Quran 2:255, quotes' : 'Search ${title.toLowerCase()}',
                          hintStyle: jakarta(15, w: FontWeight.w500, c: const Color(0xFF8A9499)),
                        ),
                      ),
                    ),
                    if (_field.text.isNotEmpty)
                      Pressable(
                        label: 'Clear',
                        onTap: () => _set(''),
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
              ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(16, 6, 16, math.max(24, mq.viewInsets.bottom)),
                  children: [...body, const BarSpace(extra: 12)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
    child: Text(
      t,
      style: jakarta(12, w: FontWeight.w700, c: const Color(0xFF8A9499)),
    ),
  );

  Widget _none(String t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
    child: Text(t, style: jakarta(14, c: SoiColors.muted)),
  );

  Widget _item(Content c, Object x) {
    if (x is ArticleIndex) {
      return _Result(
        cover: x.slug,
        title: x.title,
        sub: '${c.issueIndex[x.slug]?.$1 ?? ''} · ${x.minutes} min',
        onTap: () => Nav.issue(context, x.slug, article: x.id),
      );
    }
    if (x is IssueInfo) {
      return _Result(cover: x.slug, title: x.period, sub: 'Issue ${x.number ?? ''} · ${x.articleCount} articles', onTap: () => Nav.issue(context, x.slug));
    }
    if (x is QuranVerse) {
      return _Result(
        tile: x.ref,
        title: x.text,
        sub: 'Quran ${x.ref} · ${c.issueIndex[x.slug]?.$1 ?? ''}',
        onTap: () => Nav.issue(context, x.slug, article: x.articleId),
      );
    }
    final q = x as Quote;
    return _Result(
      tile: '❝',
      title: q.text.replaceAll(RegExp(r'^["“]|["”]$'), ''),
      sub: '${q.articleTitle} · ${q.period}',
      onTap: () => Nav.quotes(context, start: q),
    );
  }
}

/// one of the four collections, with three pictures fanned out on the right
class _Collection extends StatelessWidget {
  const _Collection({required this.name, required this.line, required this.count, required this.images, required this.onTap});
  final String name, line;

  /// left out for the issues: a total number of issues goes out of date with every new issue
  final int? count;
  final List<String> images;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const turns = [-9.0, -2.0, 7.0];
    const rights = [72.0, 36.0, 0.0];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Pressable(
        label: count == null ? name : '$name, ${fmtInt(count!)}',
        onTap: onTap,
        child: Container(
          height: 150,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [BoxShadow(color: SoiColors.lineSoft, offset: Offset(0, 1))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                right: 14,
                top: 16,
                width: 150,
                height: 120,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var k = 0; k < images.length && k < 3; k++)
                      Positioned(
                        right: rights[k],
                        top: 4,
                        width: 74,
                        height: 104,
                        child: Transform.rotate(
                          angle: turns[k] * math.pi / 180,
                          child: Container(
                            decoration: BoxDecoration(
                              color: SoiColors.teal,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [BoxShadow(color: Color(0x8C000000), blurRadius: 20, offset: Offset(0, 10), spreadRadius: -10)],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Photo(images[k], cacheWidth: 230),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                top: 0,
                bottom: 0,
                right: 170,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: cita(21, c: SoiColors.tealDark)),
                    const SizedBox(height: 2),
                    Text(line, style: jakarta(12, h: 1.35, c: SoiColors.muted)),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                bottom: 14,
                child: Text(
                  count == null ? 'Every issue' : fmtInt(count!),
                  style: jakarta(12, w: FontWeight.w800, c: SoiColors.olive),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({this.cover, this.tile, required this.title, required this.sub, required this.onTap});
  final String? cover, tile;
  final String title, sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: title,
      scale: .985,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: SoiColors.lineSoft, offset: Offset(0, 1))],
        ),
        child: Row(
          children: [
            if (cover != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: 40,
                  height: 56,
                  child: Image.asset(
                    'assets/covers/$cover.webp',
                    fit: BoxFit.cover,
                    cacheWidth: 120,
                    errorBuilder: (_, _, _) => const ColoredBox(color: SoiColors.teal),
                  ),
                ),
              )
            else
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFEEF3F4), borderRadius: BorderRadius.circular(12)),
                child: Text(
                  tile ?? '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: jakarta(tile != null && tile!.length > 5 ? 9.5 : 11, w: FontWeight.w800, c: SoiColors.teal),
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: cita(16, h: 1.3, c: SoiColors.tealDark),
                  ),
                  const SizedBox(height: 2),
                  Text(sub, style: jakarta(11.5, c: SoiColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
