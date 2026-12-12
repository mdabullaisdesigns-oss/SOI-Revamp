/// Saved (saved() in screens.js): Issues on this phone with how far each was read, saved Articles and
/// saved Quotes.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../audio/listening_bar.dart';
import '../../app/icons.dart';
import '../../data/content.dart';
import '../../data/downloads.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/common.dart';
import '../widgets/light_bar.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key, this.segment = 0});

  /// 0 Issues, 1 Articles, 2 Quotes
  final int segment;

  @override
  State<SavedScreen> createState() => SavedScreenState();
}

class SavedScreenState extends State<SavedScreen> {
  late int seg = widget.segment;

  void show(int s) => setState(() => seg = s);

  @override
  Widget build(BuildContext context) {
    final content = context.watch<Content>();
    final store = context.watch<Store>();
    final top = MediaQuery.paddingOf(context).top;

    final slivers = <Widget>[
      SliverPadding(
        padding: EdgeInsets.fromLTRB(20, top + 18, 20, 0),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Saved',
                  style: cita(32, w: FontWeight.w700, h: 1.15, c: SoiColors.tealDark),
                ),
              ),
              const SizedBox(height: 16),
              _Segments(on: seg, labels: const ['Issues', 'Articles', 'Quotes'], onTap: show),
            ],
          ),
        ),
      ),
    ];

    if (seg == 0) {
      // every issue's text ships inside the app, so all of them are on this phone; recordings are
      // downloaded on request and listed on the Downloads page
      final all = content.issues.reversed.toList();
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${all.length} issues · ${all.length} downloaded for offline', style: jakarta(13, c: SoiColors.muted)),
                const SizedBox(height: 14),
                const _RecordingsRow(),
              ],
            ),
          ),
        ),
      );
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 16, mainAxisSpacing: 12, childAspectRatio: .54),
            itemCount: all.length,
            itemBuilder: (context, i) => _IssueTile(issue: all[i], read: store.readCount(all[i].slug)),
          ),
        ),
      );
    } else if (seg == 1) {
      final l = store.savedArticles;
      slivers.add(
        l.isEmpty
            ? const _Empty(lead: 'No articles saved yet. Open any article and press ', bold: 'Save', tail: ' under its title.')
            : SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                sliver: SliverList.separated(
                  itemCount: l.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => _SavedArticle(a: l[i]),
                ),
              ),
      );
    } else {
      final l = store.savedQuotes;
      slivers.add(
        l.isEmpty
            ? const _Empty(lead: 'No quotes saved yet. Press ', bold: 'Save', tail: ' on any quote in the quotes library.', quotesLink: true)
            : SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                sliver: SliverList.separated(
                  itemCount: l.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => _SavedQuote(q: l[i], light: i.isOdd),
                ),
              ),
      );
    }
    slivers.add(const SliverToBoxAdapter(child: BarSpace(extra: 110, tabs: true)));

    return darkStatus(
      Scaffold(
        backgroundColor: SoiColors.sheet,
        body: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: slivers,
        ),
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.on, required this.labels, required this.onTap});
  final int on;
  final List<String> labels;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0xFFEEEEE5), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                selected: on == i,
                child: Pressable(
                  label: labels[i],
                  scale: .98,
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on == i ? Colors.white : Colors.white.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: on == i ? const [BoxShadow(color: Color(0x26173A48), blurRadius: 3, offset: Offset(0, 1))] : null,
                    ),
                    child: Text(
                      labels[i],
                      style: jakarta(14, w: FontWeight.w600, c: on == i ? SoiColors.tealDark : SoiColors.muted),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IssueTile extends StatelessWidget {
  const _IssueTile({required this.issue, required this.read});
  final IssueInfo issue;
  final int read;

  @override
  Widget build(BuildContext context) {
    final tot = issue.articleCount < 1 ? 1 : issue.articleCount;
    final frac = (read / tot).clamp(0.0, 1.0);
    final status = read >= tot ? 'Finished' : (read > 0 ? '$read of $tot read' : 'Not started');
    return Pressable(
      label: '${issue.label}, $status',
      onTap: () => Nav.issue(context, issue.slug),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 600 / 850,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: SoiColors.teal,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [BoxShadow(color: Color(0x4010262F), blurRadius: 18, offset: Offset(0, 8), spreadRadius: -8)],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(issue.cover, fit: BoxFit.cover, cacheWidth: 520, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                ),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                    child: Text(
                      'Offline',
                      style: jakarta(11, w: FontWeight.w700, c: SoiColors.tealDark),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            shortPeriod(issue.period),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: jakarta(15, w: FontWeight.w700, c: SoiColors.tealDark),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 4,
              child: Stack(
                children: [
                  const Positioned.fill(child: ColoredBox(color: Color(0xFFE6E4D8))),
                  FractionallySizedBox(
                    widthFactor: frac,
                    child: const ColoredBox(color: SoiColors.teal),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(status, style: jakarta(12, c: SoiColors.muted)),
        ],
      ),
    );
  }
}

class _SavedArticle extends StatelessWidget {
  const _SavedArticle({required this.a});
  final Map<String, dynamic> a;

  @override
  Widget build(BuildContext context) {
    final slug = (a['slug'] ?? '') as String;
    final title = (a['title'] ?? '') as String;
    final min = (a['min'] as num?)?.toInt() ?? 0;
    final sub = [(a['label'] ?? '') as String, if (min > 0) '$min min', if (a['audio'] == true) 'audio'].where((x) => x.isNotEmpty).join(' · ');
    return Pressable(
      label: title,
      scale: .985,
      onTap: () => Nav.issue(context, slug, article: (a['id'] ?? '') as String),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE6E4D8)),
        ),
        child: Row(
          children: [
            Cover(slug: slug, period: '', width: 56, radius: 8, shadow: false),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: cita(17, w: FontWeight.w700, h: 1.25, c: SoiColors.tealDark),
                  ),
                  const SizedBox(height: 4),
                  Text(sub, style: jakarta(12, c: SoiColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedQuote extends StatelessWidget {
  const _SavedQuote({required this.q, required this.light});
  final Map<String, dynamic> q;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final text = (q['t'] ?? '') as String;
    return Pressable(
      label: text,
      scale: .985,
      onTap: () => Nav.issue(context, (q['s'] ?? '') as String, article: (q['a'] ?? '') as String),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: light ? const Color(0xFFEEEEE5) : SoiColors.teal, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('“$text”', style: cita(19, h: 1.35, c: light ? SoiColors.tealDark : Colors.white)),
            const SizedBox(height: 10),
            Text('${q['at'] ?? ''} · Issue ${q['n'] ?? ''}', style: jakarta(12, c: light ? SoiColors.muted : SoiColors.gold)),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.lead, required this.bold, required this.tail, this.quotesLink = false});
  final String lead, bold, tail;
  final bool quotesLink;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      sliver: SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                style: jakarta(15, h: 1.6, c: SoiColors.muted),
                children: [
                  TextSpan(text: lead),
                  TextSpan(
                    text: bold,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: SoiColors.tealDark),
                  ),
                  TextSpan(text: tail),
                ],
              ),
            ),
            if (quotesLink) ...[
              const SizedBox(height: 14),
              Pressable(
                label: 'Open the quotes library',
                onTap: () => Nav.quotes(context),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(99)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Open the quotes library',
                        style: jakarta(13.5, w: FontWeight.w700, c: Colors.white),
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

/// "3 recordings on this phone · 6.2 MB" → the Downloads page
class _RecordingsRow extends StatelessWidget {
  const _RecordingsRow();

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Downloads>();
    final n = d.all.length;
    return Pressable(
      label: 'Downloads. $n recordings on this phone',
      onTap: () => Nav.downloads(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            const SoiIcon(SoiIcons.headphones, size: 20, color: SoiColors.teal, stroke: 1.9),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                n == 0 ? 'Recordings for offline listening' : '$n recording${n == 1 ? '' : 's'} on this phone · ${sizeLabel(d.totalBytes)}',
                style: jakarta(13.5, w: FontWeight.w700, c: SoiColors.tealDark),
              ),
            ),
            const SoiIcon(SoiIcons.chevRight, size: 18, color: SoiColors.muted, stroke: 2),
          ],
        ),
      ),
    );
  }
}
