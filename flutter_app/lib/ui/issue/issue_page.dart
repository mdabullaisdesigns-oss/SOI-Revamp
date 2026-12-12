/// The issue page: a full-width photo, the sheet with the issue's name and number, the other issues of
/// that year, the tabs (Read & Listen · Audio only · Quiz · PDF) and the articles, each opening in place.
library;

import 'dart:async';
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/config.dart';
import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../audio/engine.dart';
import '../../audio/full_player.dart';
import '../../audio/listening_bar.dart';
import '../../data/content.dart';
import '../../data/issue.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../util/photos.dart';
import '../shell.dart' show HomeDock;
import '../widgets/common.dart';
import '../widgets/controls.dart';
import 'article_card.dart';
import 'download_ui.dart';
import 'reader.dart';

const _heroH = 470.0;
const _sheetTop = 442.0;

class IssuePage extends StatefulWidget {
  const IssuePage({super.key, required this.slug, this.article, this.at, this.tab, this.follow = false});

  final String slug;
  final String? article, tab;
  final double? at;
  final bool follow;

  static Route<void> route(String slug, {String? article, double? at, String? tab, bool follow = false}) => MaterialPageRoute(
    settings: const RouteSettings(name: 'issue'),
    builder: (_) => IssuePage(slug: slug, article: article, at: at, tab: tab, follow: follow),
  );

  static final List<IssuePageState> _live = [];

  /// the open page for [slug] nearest the top of the stack, if any
  static IssuePageState? find(String slug) {
    for (final s in _live.reversed) {
      if (s.mounted && s.widget.slug == slug) return s;
    }
    return null;
  }

  @override
  State<IssuePage> createState() => IssuePageState();
}

class IssuePageState extends State<IssuePage> {
  final _scroll = ScrollController();
  final _photos = PhotoPicker();
  IssueData? _issue;
  Object? _error;
  String _tab = 'read';
  String? _open;
  final Map<String, GlobalKey> _cards = {};
  final Map<String, SentenceIndex> _sentences = {};
  final Map<String, GlobalKey> _ends = {};
  final _listKey = GlobalKey();
  final _dlKey = GlobalKey();
  bool _bar = false; // the fixed top bar once the photo has gone
  DateTime _lastDrag = DateTime.fromMillisecondsSinceEpoch(0);
  late final AudioEngine _engine = context.read<AudioEngine>();

  @override
  void initState() {
    super.initState();
    IssuePage._live.add(this);
    _open = widget.article;
    if (widget.tab == 'audio') _tab = 'audio';
    _scroll.addListener(_onScroll);
    _engine.sentence.addListener(_onSentence);
    final store = context.read<IssueStore>();
    _issue = store.ready[widget.slug];
    if (_issue == null) {
      store
          .load(widget.slug)
          .then(
            (d) {
              if (!mounted) return;
              setState(() => _issue = d);
              _arrive();
            },
            onError: (Object e) {
              if (mounted) setState(() => _error = e);
            },
          );
    } else {
      _arrive();
    }
  }

  @override
  void dispose() {
    IssuePage._live.remove(this);
    _engine.sentence.removeListener(_onSentence);
    _scroll.dispose();
    HomeDock.away.value = false;
    super.dispose();
  }

  /// after the first frame: open the asked-for article, start "Continue" where it was left, or the quiz
  void _arrive() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final issue = _issue!;
      if (widget.tab == 'quiz') Nav.quiz(context, widget.slug);
      final id = widget.article;
      if (id == null) return;
      final a = issue.article(id);
      if (a != null && widget.at != null && a.hasAudio && !_engine.isCurrent(issue.slug, a.id) && !_engine.playing) {
        _engine.playArticle(issue, a, at: widget.at);
      }
      focus(id, follow: widget.follow || widget.at != null, animate: false);
    });
  }

  // ------------------------------------------------------------------ open and scroll

  /// Opens [id] on the Read & Listen tab and brings it into view; with [follow], at the sentence being read.
  void focus(String id, {bool follow = false, bool animate = true}) {
    if (_issue?.article(id) == null) return;
    setState(() {
      _tab = 'read';
      _open = id;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final s = _engine.sentence.value;
      if (follow && _engine.isCurrent(widget.slug, id) && s >= 0 && _toSentence(id, s, animate: animate)) return;
      await _toCard(id, animate: animate);
    });
  }

  double get _topBarH => MediaQuery.paddingOf(context).top + 60;

  Future<void> _toCard(String id, {bool animate = true}) async {
    final ctx = _cards[id]?.currentContext;
    if (ctx == null || !_scroll.hasClients) return;
    final ro = ctx.findRenderObject() as RenderBox;
    final vp = RenderAbstractViewport.of(ro);
    final to = (vp.getOffsetToReveal(ro, 0).offset - _topBarH - 8).clamp(0.0, _scroll.position.maxScrollExtent);
    await _go(to, animate);
  }

  /// scrolls so sentence [s] of [id] sits a little above the middle; false when it is not drawn yet
  bool _toSentence(String id, int s, {bool animate = true, bool onlyIfAway = false}) {
    final hit = _sentences[id]?.find(s);
    if (hit == null || !_scroll.hasClients) return false;
    final (ro, rect) = hit;
    if (!ro.attached) return false;
    final h = _scroll.position.viewportDimension;
    if (onlyIfAway) {
      final y = ro.localToGlobal(rect.topLeft).dy;
      if (y > h * .25 && y + rect.height < h * .7) return true;
    }
    final vp = RenderAbstractViewport.of(ro);
    final top = vp.getOffsetToReveal(ro, 0, rect: rect).offset;
    final to = (top - h * .38).clamp(0.0, _scroll.position.maxScrollExtent);
    _go(to, animate);
    return true;
  }

  Future<void> _go(double to, bool animate) async {
    if (!animate) {
      _scroll.jumpTo(to);
      return;
    }
    final d = (to - _scroll.offset).abs();
    await _scroll.animateTo(
      to,
      duration: Duration(milliseconds: (350 + d / 8).clamp(350, 900).round()),
      curve: Curves.easeInOutCubic,
    );
  }

  /// Read along: the page follows the voice, unless the reader has just scrolled by hand.
  void _onSentence() {
    final t = _engine.track;
    if (!mounted || t == null || t.slug != widget.slug || _open != t.id || _tab != 'read') return;
    if (!context.read<Store>().readAlong || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (DateTime.now().difference(_lastDrag) < const Duration(seconds: 3)) return;
    final s = _engine.sentence.value;
    if (s >= 0) _toSentence(t.id, s, onlyIfAway: true);
  }

  /// the download button on the photo: scroll to the card that saves every recording of the issue
  void _toDownloads() {
    final issue = _issue;
    if (issue == null || issue.withAudio.isEmpty) {
      toast(context, issue == null ? 'The issue is still opening' : 'This issue has no recordings to save');
      return;
    }
    if (_tab != 'audio') setState(() => _tab = 'audio');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _dlKey.currentContext;
      if (c != null) Scrollable.ensureVisible(c, alignment: .3, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
    });
  }

  void _onScroll() {
    final on = _scroll.offset > _heroH - 60 - MediaQuery.paddingOf(context).top;
    if (on != _bar) setState(() => _bar = on);
    // the way-home button slips away while reading down and comes back on the way up
    final dir = _scroll.position.userScrollDirection;
    if (_scroll.offset < _heroH) {
      HomeDock.away.value = false;
    } else if (dir == ScrollDirection.reverse) {
      HomeDock.away.value = true;
    } else if (dir == ScrollDirection.forward) {
      HomeDock.away.value = false;
    }
    _checkEnd();
  }

  Timer? _endT;

  /// an article counts as read once its end box comes into view
  void _checkEnd() {
    if (_endT != null) return;
    _endT = Timer(const Duration(milliseconds: 400), () {
      _endT = null;
      final id = _open;
      if (!mounted || id == null) return;
      final ro = _ends[id]?.currentContext?.findRenderObject() as RenderBox?;
      if (ro == null || !ro.attached) return;
      final y = ro.localToGlobal(Offset.zero).dy;
      if (y < MediaQuery.sizeOf(context).height - 40) {
        final store = context.read<Store>();
        if (!store.isRead(widget.slug, id)) store.markRead(widget.slug, id);
      }
    });
  }

  void _toggle(String id) {
    if (_open == id) {
      setState(() => _open = null);
      return;
    }
    setState(() => _open = id);
    WidgetsBinding.instance.addPostFrameCallback((_) => _toCard(id));
  }

  void _toList() {
    setState(() => _open = null);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ctx = _listKey.currentContext;
      if (ctx == null) return;
      final ro = ctx.findRenderObject() as RenderBox;
      final to = (RenderAbstractViewport.of(ro).getOffsetToReveal(ro, 0).offset - _topBarH - 120).clamp(0.0, _scroll.position.maxScrollExtent);
      _go(to, true);
    });
  }

  void _next(Article a) {
    final issue = _issue!;
    if (a.index + 1 >= issue.articles.length) return;
    final n = issue.articles[a.index + 1];
    if (_engine.playing && _engine.track?.slug == issue.slug && n.hasAudio) _engine.playArticle(issue, n);
    _toggle(n.id);
  }

  void _pdf() {
    final p = _issue?.pdf ?? '';
    if (p.isEmpty) {
      toast(context, 'The PDF is not available for this issue');
    } else {
      Nav.pdf(context, p, title: shortPeriod(_issue!.period));
    }
  }

  void _share() {
    final i = _issue;
    if (i == null) return;
    SharePlus.instance.share(
      ShareParams(text: '${i.number != null ? 'Spirit of Islam, Issue ${i.number}' : 'Spirit of Islam'} · ${i.period}\n${SoiConfig.site}/issues/${i.slug}/'),
    );
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final issue = _issue;
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _bar
          ? SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent)
          : SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: listBg,
        body: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n is ScrollStartNotification && n.dragDetails != null || n is ScrollUpdateNotification && n.dragDetails != null) {
                  _lastDrag = DateTime.now();
                }
                return false;
              },
              child: CustomScrollView(
                controller: _scroll,
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(
                    child: Stack(
                      children: [
                        _Hero(scroll: _scroll, photo: _photos.path('issue${widget.slug}')),
                        Padding(
                          padding: const EdgeInsets.only(top: _sheetTop),
                          child: issue == null ? _Loading(error: _error) : _sheetAndList(issue),
                        ),
                      ],
                    ),
                  ),
                  const SliverToBoxAdapter(child: BarSpace(extra: 24)),
                ],
              ),
            ),
            // the buttons on the photo
            Positioned(
              top: top + 12,
              left: 14,
              right: 14,
              child: Row(
                children: [
                  RoundBtn(icon: SoiIcons.back, label: 'Back', onTap: () => Navigator.of(context).maybePop()),
                  const Spacer(),
                  RoundBtn(icon: SoiIcons.share, label: 'Share this issue', onTap: _share),
                  const SizedBox(width: 10),
                  RoundBtn(icon: SoiIcons.download, label: 'Save this issue on the phone', onTap: _toDownloads),
                ],
              ),
            ),
            // the bar that takes over once the photo has scrolled away
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !_bar,
                child: AnimatedOpacity(
                  opacity: _bar ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: _TopBar(title: issue?.period ?? '', onBack: () => Navigator.of(context).maybePop(), onShare: _share),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetAndList(IssueData issue) {
    final content = context.read<Content>();
    final info = content.issue(issue.slug);
    final withAudio = issue.withAudio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: SoiColors.sheet,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.only(top: 11, bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: const Color(0xFFD9D6C9), borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                child: _Head(issue: issue, info: info, audio: withAudio.length),
              ),
              const SizedBox(height: 18),
              _Years(issue: issue, info: info),
              const SizedBox(height: 18),
              _Tabs(
                tab: _tab,
                pdf: issue.pdf.isNotEmpty,
                hasAudio: withAudio.isNotEmpty,
                onTab: (t) {
                  if (t == 'quiz') {
                    Nav.quiz(context, issue.slug);
                  } else if (t == 'pdf') {
                    _pdf();
                  } else {
                    setState(() => _tab = t);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        KeyedSubtree(
          key: _listKey,
          child: _tab == 'audio'
              ? Column(
                  children: [
                    DownloadAllCard(key: _dlKey, issue: issue),
                    for (final a in withAudio)
                      AudioRow(
                        issue: issue,
                        article: a,
                        onOpen: () async {
                          if (!_engine.isCurrent(issue.slug, a.id)) _engine.playArticle(issue, a);
                          openFullPlayer(context);
                        },
                      ),
                  ],
                )
              : Column(
                  children: [
                    for (final a in issue.articles)
                      ArticleCard(
                        key: _cards.putIfAbsent(a.id, GlobalKey.new),
                        issue: issue,
                        article: a,
                        open: _open == a.id,
                        index: _sentences.putIfAbsent(a.id, SentenceIndex.new),
                        endKey: _ends.putIfAbsent(a.id, GlobalKey.new),
                        onToggle: () => _toggle(a.id),
                        onNext: a.index + 1 < issue.articles.length ? () => _next(a) : null,
                        onAll: _toList,
                        onQuiz: () => Nav.quiz(context, issue.slug),
                        onPdf: _pdf,
                        onSentence: (s) {
                          if (_engine.isCurrent(issue.slug, a.id)) _engine.seekSentence(issue, a, s);
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// The photo, which moves a little slower than the page.
class _Hero extends StatelessWidget {
  const _Hero({required this.scroll, required this.photo});
  final ScrollController scroll;
  final String photo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _heroH,
      width: double.infinity,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: scroll,
          builder: (context, child) {
            final o = scroll.hasClients ? scroll.offset : 0.0;
            // pulled down: the photo grows; scrolled up: it drifts at 40% speed
            return Transform.translate(
              offset: Offset(0, o < 0 ? o : o * .4),
              child: Transform.scale(scale: o < 0 ? 1 + (-o / _heroH) : 1, alignment: Alignment.bottomCenter, child: child),
            );
          },
          child: Photo(photo, cacheWidth: 1200),
        ),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.issue, required this.info, required this.audio});
  final IssueData issue;
  final IssueInfo? info;
  final int audio;

  @override
  Widget build(BuildContext context) {
    final year = RegExp(r'(19|20)\d\d').firstMatch(issue.period)?.group(0) ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ColorFiltered(
              colorFilter: const ColorFilter.mode(SoiColors.teal, BlendMode.srcIn),
              child: Opacity(opacity: .75, child: Image.asset('assets/brand/Peogen-logo.png', width: 19, height: 18)),
            ),
            const SizedBox(width: 7),
            Text(
              'Spirit of Islam${year.isNotEmpty ? ' · $year' : ''}',
              style: jakarta(13, w: FontWeight.w500, c: SoiColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(issue.period, style: cita(30, h: 1.12, c: SoiColors.tealDark)),
            ),
            if (issue.number != null) ...[
              const SizedBox(width: 12),
              Container(
                width: 58,
                height: 55,
                decoration: BoxDecoration(color: const Color(0xFFE4EEF0), borderRadius: BorderRadius.circular(16)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${issue.number}', style: cita(24, h: 1, c: SoiColors.crimson)),
                    const SizedBox(height: 4),
                    Text(
                      'ISSUE',
                      style: jakarta(10, w: FontWeight.w800, c: SoiColors.tealDark, ls: 1.4, h: 1),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${issue.articles.length} articles${audio > 0 ? ' · $audio to listen' : ''}',
          style: jakarta(13.5, w: FontWeight.w500, c: SoiColors.muted),
        ),
      ],
    );
  }
}

/// The other issues of the same year, newest first, then "All issues".
class _Years extends StatefulWidget {
  const _Years({required this.issue, required this.info});
  final IssueData issue;
  final IssueInfo? info;

  @override
  State<_Years> createState() => _YearsState();
}

class _YearsState extends State<_Years> {
  final _ctl = ScrollController();
  final _on = GlobalKey();

  static const _ms = {
    'January': 'Jan',
    'February': 'Feb',
    'March': 'Mar',
    'April': 'Apr',
    'May': 'May',
    'June': 'Jun',
    'July': 'Jul',
    'August': 'Aug',
    'September': 'Sep',
    'October': 'Oct',
    'November': 'Nov',
    'December': 'Dec',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // centre the open issue's chip, scrolling only this strip (never the page around it)
      final c = _on.currentContext;
      if (c == null || !mounted || !_ctl.hasClients) return;
      final box = c.findRenderObject() as RenderBox?;
      if (box == null) return;
      final reveal = RenderAbstractViewport.of(box).getOffsetToReveal(box, .5).offset;
      _ctl.jumpTo(reveal.clamp(0.0, _ctl.position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = context.read<Content>().issues;
    final year = widget.info?.year;
    final same = year == null ? <IssueInfo>[] : all.where((x) => x.year == year).toList();
    final shown = (same.length > 6 ? same.sublist(same.length - 6) : same).reversed.toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 56,
      child: ListView(
        controller: _ctl,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          for (final x in shown) ...[
            _chip(
              key: x.slug == widget.issue.slug ? _on : null,
              on: x.slug == widget.issue.slug,
              cover: x.slug,
              big: x.months.replaceAllMapped(RegExp(r'[A-Z][a-z]+'), (m) => _ms[m[0]] ?? m[0]!),
              small: 'No. ${x.number ?? ''}',
              label: x.period,
              onTap: x.slug == widget.issue.slug ? null : () => Navigator.of(context).pushReplacement(IssuePage.route(x.slug)),
            ),
            const SizedBox(width: 10),
          ],
          _chip(big: 'All', small: 'issues', label: 'All issues', onTap: () => Nav.archive(context)),
        ],
      ),
    );
  }

  Widget _chip({Key? key, bool on = false, String? cover, required String big, required String small, required String label, VoidCallback? onTap}) {
    // the strip has a fixed height, so its two short lines grow only a little with large text
    return Pressable(
      key: key,
      label: label,
      onTap: onTap,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
          decoration: BoxDecoration(
            color: on ? SoiColors.teal : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: on ? null : Border.all(color: SoiColors.lineSoft),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 40,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), color: on ? SoiColors.tealDark : SoiColors.sheet),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: cover != null
                    ? Image.asset(
                        'assets/covers/$cover.webp',
                        fit: BoxFit.cover,
                        width: 28,
                        height: 40,
                        cacheWidth: 84,
                        errorBuilder: (_, _, _) => const SizedBox(),
                      )
                    : const SoiIcon(SoiIcons.archive, size: 16, color: SoiColors.teal),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    big,
                    style: jakarta(13, w: FontWeight.w700, c: on ? Colors.white : SoiColors.tealDark),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    small,
                    style: jakarta(11.5, w: FontWeight.w600, c: on ? SoiColors.gold : SoiColors.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.tab, required this.onTab, required this.pdf, required this.hasAudio});
  final String tab;
  final ValueChanged<String> onTab;
  final bool pdf, hasAudio;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ('read', SoiIcons.book, 'Read & Listen'),
      if (hasAudio) ('audio', SoiIcons.headphones, 'Audio only'),
      ('quiz', SoiIcons.quiz, 'Quiz'),
      if (pdf) ('pdf', SoiIcons.pdf, 'PDF'),
    ];
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          for (final t in tabs) ...[
            Pressable(
              label: t.$3,
              onTap: () => onTab(t.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: tab == t.$1 ? SoiColors.tealDark : const Color(0xFFDDE9EC), borderRadius: BorderRadius.circular(99)),
                child: Row(
                  children: [
                    SoiIcon(t.$2, size: 18, color: tab == t.$1 ? Colors.white : SoiColors.teal, stroke: 2),
                    const SizedBox(width: 8),
                    Text(
                      t.$3,
                      style: jakarta(14, w: FontWeight.w700, c: tab == t.$1 ? Colors.white : SoiColors.teal),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onBack, required this.onShare});
  final String title;
  final VoidCallback onBack, onShare;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: EdgeInsets.fromLTRB(12, top + 8, 12, 8),
          decoration: const BoxDecoration(
            color: Color(0xEBF4F2EA),
            border: Border(bottom: BorderSide(color: SoiColors.lineSoft)),
          ),
          child: Row(
            children: [
              RoundBtn(icon: SoiIcons.back, label: 'Back', onTap: onBack, border: true),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: jakarta(15, w: FontWeight.w700, c: SoiColors.tealDark),
                ),
              ),
              RoundBtn(icon: SoiIcons.share, label: 'Share this issue', onTap: onShare, border: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({this.error});
  final Object? error;

  @override
  Widget build(BuildContext context) => Container(
    height: 400,
    decoration: const BoxDecoration(
      color: SoiColors.sheet,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    alignment: Alignment.center,
    child: error != null
        ? Padding(
            padding: const EdgeInsets.all(32),
            child: Text('This issue could not be opened.', style: jakarta(15, c: SoiColors.muted)),
          )
        : const CircularProgressIndicator(color: SoiColors.teal, strokeWidth: 2.4),
  );
}
