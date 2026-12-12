/// Archive (E1 in the current app): search, year chips that follow the scroll, the newest issue, then a
/// sideways row of covers for every year.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../audio/listening_bar.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../util/photos.dart';
import '../shell.dart';
import '../widgets/common.dart';
import '../widgets/light_bar.dart';

class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key, this.inTab = false, this.year});

  /// shown as the Archive tab (back goes Home) rather than pushed
  final bool inTab;

  /// open at this year
  final int? year;

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  final _scroll = ScrollController();
  final _chips = ScrollController();
  final _photos = PhotoPicker();
  final Map<int, GlobalKey> _yearKeys = {};
  final Map<int, GlobalKey> _chipKeys = {};
  final _slot = GlobalKey();
  final _chipsTop = ValueNotifier<double?>(null);
  final _stuck = ValueNotifier<bool>(false);
  int? _on;
  bool _jumping = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_spySoon);
    _scroll.addListener(_place);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    if (widget.year != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toYear(widget.year!, animate: false));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _chips.dispose();
    _chipsTop.dispose();
    _stuck.dispose();
    super.dispose();
  }

  /// the year chips ride with the page until they reach the top bar, then stay under it
  double? _slotAt; // where the chips sit in the page, measured after layout

  void _measure() {
    final box = _slot.currentContext?.findRenderObject() as RenderBox?;
    final stack = mounted ? context.findRenderObject() as RenderBox? : null;
    if (box == null || stack == null || !box.attached || !_scroll.hasClients) return;
    _slotAt = box.localToGlobal(Offset.zero, ancestor: stack).dy + _scroll.offset;
    _place();
  }

  void _place() {
    final at = _slotAt;
    if (at == null || !_scroll.hasClients) return;
    final y = at - _scroll.offset;
    _chipsTop.value = y < _barH ? _barH : y;
    _stuck.value = y < _barH;
  }

  double get _barH => MediaQuery.paddingOf(context).top + 56;

  bool _spyQueued = false;

  /// after the frame, once the rows have moved
  void _spySoon() {
    if (_spyQueued) return;
    _spyQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _spyQueued = false;
      if (mounted) _spy();
    });
  }

  /// the year chip follows the year on screen
  void _spy() {
    if (_jumping) return;
    int? cur;
    for (final e in _yearKeys.entries) {
      final box = e.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy < _barH + 124) cur = e.key;
    }
    if (cur != null && cur != _on) _select(cur);
  }

  void _select(int y) {
    setState(() => _on = y);
    final c = _chipKeys[y]?.currentContext;
    final box = c?.findRenderObject() as RenderBox?;
    if (box == null || !_chips.hasClients) return;
    final x = _chips.offset + box.localToGlobal(Offset.zero).dx - 60;
    _chips.animateTo(x.clamp(0.0, _chips.position.maxScrollExtent), duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  }

  Future<void> _toYear(int y, {bool animate = true}) async {
    final c = _yearKeys[y]?.currentContext;
    if (c == null) return;
    _select(y);
    final box = c.findRenderObject() as RenderBox;
    final to = (_scroll.offset + box.localToGlobal(Offset.zero).dy - _barH - 52).clamp(0.0, _scroll.position.maxScrollExtent);
    _jumping = true;
    if (animate) {
      await _scroll.animateTo(to, duration: const Duration(milliseconds: 520), curve: Curves.easeInOutCubic);
    } else {
      _scroll.jumpTo(to);
    }
    _jumping = false;
  }

  void _back() {
    if (widget.inTab) {
      AppShell.of(context)?.go(0);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = context.watch<Content>();
    final store = context.watch<Store>();
    final read = store.read;
    final byYear = <int, List<IssueInfo>>{};
    for (final i in content.issues) {
      byYear.putIfAbsent(i.year, () => []).add(i);
    }
    final years = byYear.keys.toList()..sort((a, b) => b.compareTo(a));
    final latest = content.latest;
    _on ??= years.isEmpty ? null : years.first;
    for (final y in years) {
      _yearKeys.putIfAbsent(y, GlobalKey.new);
      _chipKeys.putIfAbsent(y, GlobalKey.new);
    }

    return darkStatus(
      Scaffold(
        backgroundColor: pageBg,
        body: Stack(
          children: [
            CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              slivers: [
                SliverToBoxAdapter(child: SizedBox(height: _barH)),
                if (latest != null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Archive', style: jakarta(13, c: SoiColors.muted)),
                          const SizedBox(height: 2),
                          Semantics(
                            header: true,
                            child: Text('Every issue since ${years.last}', style: cita(28, h: 1.15, c: SoiColors.tealDark)),
                          ),
                          const SizedBox(height: 12),
                          SearchPill(hint: 'Search an issue or article…', onTap: () => Nav.search(context)),
                        ],
                      ),
                    ),
                  ),
                SliverToBoxAdapter(child: SizedBox(key: _slot, height: 52)),
                if (latest != null) ...[
                  const SliverToBoxAdapter(
                    child: _RowHead(title: 'Featured', side: 'Latest'),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: _Featured(issue: latest, photo: _photos.path('issue${latest.slug}')),
                    ),
                  ),
                ],
                for (final y in years)
                  SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: _YearHead(key: _yearKeys[y], year: y, count: byYear[y]!.length),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 236,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                            itemCount: byYear[y]!.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 12),
                            itemBuilder: (context, k) {
                              final l = byYear[y]!.reversed.toList();
                              final x = l[k];
                              final n = read[x.slug]?.length ?? 0;
                              return _Cover(issue: x, readFrac: x.articleCount > 0 ? (n / x.articleCount).clamp(0.0, 1.0) : 0);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                SliverToBoxAdapter(
                  child: BarSpace(extra: widget.inTab ? 96 : 24, tabs: widget.inTab),
                ),
              ],
            ),
            ValueListenableBuilder<double?>(
              valueListenable: _chipsTop,
              builder: (context, top, child) => Positioned(left: 0, right: 0, top: top ?? -200, child: child!),
              child: _ChipRow(controller: _chips, years: years, on: _on, keys: _chipKeys, stuck: _stuck, onTap: _toYear),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LightBar(title: 'Archive', onBack: _back),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowHead extends StatelessWidget {
  const _RowHead({required this.title, required this.side});
  final String title, side;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: cita(21, c: SoiColors.tealDark)),
            ),
          ),
          Text(
            side,
            style: jakarta(12.5, w: FontWeight.w600, c: SoiColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.controller, required this.years, required this.on, required this.keys, required this.stuck, required this.onTap});
  final ScrollController controller;
  final List<int> years;
  final int? on;
  final Map<int, GlobalKey> keys;
  final ValueNotifier<bool> stuck;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: stuck,
      builder: (context, s, child) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: s ? pageBg.withValues(alpha: .97) : pageBg.withValues(alpha: 0),
          border: Border(bottom: BorderSide(color: s ? SoiColors.lineSoft : Colors.transparent)),
        ),
        child: child,
      ),
      child: SizedBox(
        height: 52,
        child: SingleChildScrollView(
          controller: controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Row(
            children: [
              for (final y in years) ...[
                Pressable(
                  key: keys[y],
                  label: '$y',
                  onTap: () => onTap(y),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: on == y ? SoiColors.tealDark : const Color(0xFFDDE9EC), borderRadius: BorderRadius.circular(99)),
                    child: Text(
                      '$y',
                      style: jakarta(13.5, w: FontWeight.w700, c: on == y ? Colors.white : SoiColors.teal),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "2026 · 6 issues" above a year's row (the chips above say which year is on screen)
class _YearHead extends StatelessWidget {
  const _YearHead({super.key, required this.year, required this.count});
  final int year, count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text('$year', style: cita(21, c: SoiColors.tealDark)),
            ),
          ),
          Text(
            '$count issue${count == 1 ? '' : 's'}',
            style: jakarta(12.5, w: FontWeight.w600, c: SoiColors.muted),
          ),
        ],
      ),
    );
  }
}

class _Featured extends StatelessWidget {
  const _Featured({required this.issue, required this.photo});
  final IssueInfo issue;
  final String photo;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: 'Issue ${issue.number ?? ''}, ${issue.period}',
      onTap: () => Nav.issue(context, issue.slug),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 200,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Photo(photo, cacheWidth: 1100),
              const Veil(from: .35, alpha: .82),
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (issue.number != null) Text('ISSUE ${issue.number}', style: kicker(10.5, em: .14)),
                    Text(issue.period, style: cita(22, c: Colors.white)),
                    Text(
                      '${issue.articleCount} articles${issue.audioCount > 0 ? ' · ${issue.audioCount} to listen' : ''}',
                      style: jakarta(12.5, c: Colors.white.withValues(alpha: .85)),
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
}

/// one issue in a year's row: its cover with the number, how much has been read, and the months
class _Cover extends StatelessWidget {
  const _Cover({required this.issue, required this.readFrac});
  final IssueInfo issue;
  final double readFrac;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: 'Issue ${issue.number ?? ''}, ${issue.period}',
      onTap: () => Nav.issue(context, issue.slug),
      child: SizedBox(
        width: 124,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 124,
              height: 124 * 850 / 600,
              decoration: BoxDecoration(
                color: SoiColors.teal,
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [BoxShadow(color: Color(0x9910262F), blurRadius: 22, offset: Offset(0, 12), spreadRadius: -14)],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(issue.cover, fit: BoxFit.contain, cacheWidth: 372, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                  if (issue.number != null)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        height: 22,
                        constraints: const BoxConstraints(minWidth: 22),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: SoiColors.tealDark.withValues(alpha: .85), borderRadius: BorderRadius.circular(99)),
                        child: Text(
                          '${issue.number}',
                          style: jakarta(11, w: FontWeight.w700, c: Colors.white),
                        ),
                      ),
                    ),
                  if (readFrac > 0)
                    Positioned(
                      left: 0,
                      bottom: 0,
                      height: 3,
                      width: 124 * readFrac,
                      child: const ColoredBox(color: SoiColors.gold),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              issue.months,
              maxLines: 2,
              style: jakarta(13, w: FontWeight.w600, h: 1.25, c: SoiColors.tealDark),
            ),
          ],
        ),
      ),
    );
  }
}
