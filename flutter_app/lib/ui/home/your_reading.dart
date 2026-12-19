import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/common.dart';

/// "Your reading" (you() in site/site.js): progress in an issue, suggestions and a topic donut. Until the reader
/// has finished 5 articles on 3 topics it shows a sample, with a note that says so.
class YourReading extends StatefulWidget {
  const YourReading({super.key});

  @override
  State<YourReading> createState() => _YourReadingState();
}

class _YourReadingState extends State<YourReading> {
  int panel = 0;

  @override
  Widget build(BuildContext context) {
    final content = context.watch<Content>();
    final store = context.watch<Store>();
    final data = ReadingData.from(content, store);
    if (data == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 28, 14, 0),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: SoiColors.lineSoft),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('Your reading', style: cita(22, c: SoiColors.tealDark)),
            ),
            const SizedBox(height: 14),
            if (data.demo) ...[_DemoNote(signedIn: store.signedIn), const SizedBox(height: 14)],
            _Segments(value: panel, onChanged: (v) => setState(() => panel = v)),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: KeyedSubtree(
                key: ValueKey(panel),
                child: switch (panel) {
                  0 => _ProgressPanel(data: data),
                  1 => _Suggestions(data: data),
                  _ => _TopicsPanel(data: data),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The figures behind the three panels.
class ReadingData {
  ReadingData({
    required this.demo,
    required this.recentSlug,
    required this.recentPeriod,
    required this.done,
    required this.total,
    required this.next,
    required this.suggestions,
    required this.parts,
    required this.readCount,
  });

  final bool demo;
  final String recentSlug, recentPeriod;
  final int done, total, readCount;
  final ArticleIndex? next;
  final List<(ArticleIndex, String)> suggestions;
  final List<(String, int)> parts;

  static ReadingData? from(Content content, Store store) {
    final all = content.articles;
    if (all.isEmpty || content.issueIndex.isEmpty) return null;
    final by = <String, List<ArticleIndex>>{};
    for (final a in all) {
      by.putIfAbsent(a.slug, () => []).add(a);
    }
    final latest = (content.issueIndex.keys.toList()..sort()).last;
    var read = store.read;
    var realN = 0;
    final realT = <String>{};
    for (final a in all) {
      if (read[a.slug]?.containsKey(a.id) ?? false) {
        realN++;
        realT.addAll(a.topics);
      }
    }
    final demo = realN < 5 || realT.length < 3;
    if (demo) {
      final fake = <String, Map<String, int>>{};
      final now = DateTime.now().millisecondsSinceEpoch;
      void mark(ArticleIndex a, int k) => fake.putIfAbsent(a.slug, () => {})[a.id] = now - k * 3600000;
      final first = (by[latest] ?? const []).take(7).toList();
      for (var k = 0; k < first.length; k++) {
        mark(first[k], k);
      }
      final others = all.where((a) => a.topics.isNotEmpty && a.slug != latest).toList();
      final every = [
        for (var k = 0; k < others.length; k++)
          if (k % 37 == 0) others[k],
      ].take(12).toList();
      for (var k = 0; k < every.length; k++) {
        mark(every[k], k + 8);
      }
      read = fake;
    }
    bool isRead(ArticleIndex a) => read[a.slug]?.containsKey(a.id) ?? false;

    // 1. progress: the issue read most recently, else the latest
    String recent = latest;
    var best = -1;
    read.forEach((s, m) {
      final t = m.values.fold<int>(0, math.max);
      if (t > best) {
        best = t;
        recent = s;
      }
    });
    if (!content.issueIndex.containsKey(recent)) recent = latest;
    final list = by[recent] ?? const <ArticleIndex>[];
    final done = list.where(isRead).length;
    final total = content.issueIndex[recent]!.$3 > 0 ? content.issueIndex[recent]!.$3 : list.length;
    ArticleIndex? next;
    for (final a in list) {
      if (!isRead(a)) {
        next = a;
        break;
      }
    }

    // 3. topics of the articles read
    final tc = <String, int>{};
    var nread = 0;
    for (final a in all) {
      if (isRead(a)) {
        nread++;
        for (final t in (a.topics.isEmpty ? const ['Other'] : a.topics)) {
          tc[t] = (tc[t] ?? 0) + 1;
        }
      }
    }
    final tops = tc.keys.toList()..sort((x, y) => tc[y]!.compareTo(tc[x]!));
    final parts = [for (final t in tops.take(4)) (t, tc[t]!)];
    final rest = tops.skip(4).fold<int>(0, (n, t) => n + tc[t]!);
    if (rest > 0) parts.add(('Other topics', rest));

    // 2. suggestions: unread articles on your top topics, then the latest issue, then the archive
    final rnd = math.Random(DateTime.now().millisecondsSinceEpoch ~/ 86400000);
    final pick = <(ArticleIndex, String)>[];
    final seen = <String>{};
    void add(ArticleIndex? a, String why) {
      if (a == null || isRead(a) || pick.length >= 3 || !seen.add('${a.slug}${a.id}')) return;
      pick.add((a, why));
    }

    for (final t in tops.take(2)) {
      final l = all.where((a) => a.topics.contains(t) && !isRead(a)).toList();
      for (var k = 0; k < 3 && l.isNotEmpty; k++) {
        add(l[rnd.nextInt(l.length)], 'Because you read about $t');
      }
    }
    for (final a in by[latest] ?? const <ArticleIndex>[]) {
      add(a, 'From the latest issue');
    }
    for (var k = 0; k < 20 && pick.length < 3; k++) {
      add(all[rnd.nextInt(all.length)], 'From the archive');
    }

    return ReadingData(
      demo: demo,
      recentSlug: recent,
      recentPeriod: content.issueIndex[recent]!.$1,
      done: done,
      total: total,
      next: next,
      suggestions: pick,
      parts: parts,
      readCount: nread,
    );
  }
}

class _DemoNote extends StatelessWidget {
  const _DemoNote({required this.signedIn});
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF7DF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEFE6B0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(signedIn ? 'A sample for now' : 'This is how it will look', style: cita(17.6, c: SoiColors.tealDark)),
          const SizedBox(height: 4),
          Text(
            signedIn
                ? 'Read a few more articles on different topics and your own progress, suggestions and topics will replace this sample.'
                : 'Sign in and start reading: your own progress, suggestions and topics appear here, on every device.',
            style: jakarta(13.5, h: 1.55, c: const Color(0xFF4A5A60)),
          ),
          if (!signedIn) ...[
            const SizedBox(height: 12),
            Pressable(
              label: 'Sign in',
              onTap: () => Nav.signIn(context),
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  'Sign in',
                  style: jakarta(14, w: FontWeight.w700, c: Colors.white),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = ['Progress', 'For you', 'Topics'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: SoiColors.cream, borderRadius: BorderRadius.circular(99)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == value,
                button: true,
                label: labels[i],
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == value ? SoiColors.teal : Colors.transparent,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: i == value ? const [BoxShadow(color: Color(0x40173A48), blurRadius: 8, offset: Offset(0, 3))] : null,
                    ),
                    child: Text(
                      labels[i],
                      style: jakarta(13, w: FontWeight.w700, c: i == value ? Colors.white : SoiColors.muted),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _abbr(String period) => period.replaceAllMapped(RegExp(r'([A-Za-z]{3})[a-z]+'), (m) => m[1]!);

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.data});
  final ReadingData data;

  @override
  Widget build(BuildContext context) {
    final pc = data.total > 0 ? (data.done / data.total * 100).round() : 0;
    final n = data.next;
    return Row(
      children: [
        SizedBox(
          width: 104,
          height: 104,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pc / 100),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => CustomPaint(
              painter: _Ring(v),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$pc%',
                      style: cita(22, w: FontWeight.w700, c: SoiColors.tealDark),
                    ),
                    SizedBox(
                      width: 62,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_abbr(data.recentPeriod), maxLines: 1, style: jakarta(9.5, c: SoiColors.muted)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${data.done} of ${data.total} articles',
                style: cita(18.4, w: FontWeight.w700, c: SoiColors.tealDark),
              ),
              const SizedBox(height: 4),
              Text(
                n != null ? 'Next: ${n.title} · ${n.minutes} min' : 'Issue complete, well done!',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: jakarta(13, h: 1.4, c: SoiColors.muted),
              ),
              const SizedBox(height: 10),
              Pressable(
                onTap: () => n != null ? Nav.issue(context, n.slug, article: n.id) : Nav.archive(context),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: n != null ? SoiColors.teal : Colors.transparent,
                    borderRadius: BorderRadius.circular(99),
                    border: n != null ? null : Border.all(color: SoiColors.teal, width: 1.5),
                  ),
                  child: Text(
                    n == null
                        ? 'Choose another issue'
                        : data.done > 0
                        ? 'Continue'
                        : 'Start reading',
                    style: jakarta(13.5, w: FontWeight.w700, c: n != null ? Colors.white : SoiColors.teal),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120;
    final c = Offset(size.width / 2, size.height / 2);
    final r = 50 * s;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12 * s
        ..color = SoiColors.cream,
    );
    if (v > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12 * s
          ..strokeCap = StrokeCap.round
          ..color = SoiColors.teal,
      );
    }
  }

  @override
  bool shouldRepaint(_Ring old) => old.v != v;
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.data});
  final ReadingData data;

  @override
  Widget build(BuildContext context) {
    final content = context.read<Content>();
    return Column(
      children: [
        for (final (a, why) in data.suggestions)
          Pressable(
            label: a.title,
            onTap: () => Nav.issue(context, a.slug, article: a.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Cover(slug: a.slug, period: content.issueIndex[a.slug]?.$1 ?? '', width: 44, radius: 4, shadow: false),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: cita(16.3, h: 1.2, c: SoiColors.tealDark),
                        ),
                        const SizedBox(height: 3),
                        Text('$why · ${content.issueIndex[a.slug]?.$1 ?? ''}', maxLines: 2, style: jakarta(12, h: 1.35, c: SoiColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

const _donut = [Color(0xFF204E60), Color(0xFFD4CC73), Color(0xFFEA3451), Color(0xFF7FA7B5), Color(0xFFB49A6A)];

class _TopicsPanel extends StatelessWidget {
  const _TopicsPanel({required this.data});
  final ReadingData data;

  @override
  Widget build(BuildContext context) {
    if (data.readCount == 0) {
      return Text('Read a few articles and a picture of your reading appears here, by topic.', style: jakarta(13.5, h: 1.5, c: SoiColors.muted));
    }
    final tot = data.parts.fold<int>(0, (n, p) => n + p.$2);
    return Row(
      children: [
        SizedBox(
          width: 92,
          height: 92,
          child: CustomPaint(
            painter: _Donut([for (final p in data.parts) p.$2 / tot]),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${data.readCount}',
                    style: cita(22, w: FontWeight.w700, c: SoiColors.tealDark),
                  ),
                  Text('read', style: jakarta(10, c: SoiColors.muted)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var k = 0; k < data.parts.length; k++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: _donut[k], borderRadius: BorderRadius.circular(3)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          data.parts[k].$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: jakarta(13, c: SoiColors.tealDark),
                        ),
                      ),
                      Text('${(data.parts[k].$2 / tot * 100).round()}%', style: jakarta(13, c: SoiColors.muted)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Donut extends CustomPainter {
  _Donut(this.parts);
  final List<double> parts;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 42;
    final rect = Rect.fromCircle(center: Offset(size.width / 2, size.height / 2), radius: 15.9 * s);
    var start = -math.pi / 2;
    for (var k = 0; k < parts.length; k++) {
      final sweep = parts[k] * 2 * math.pi;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5 * s
          ..color = _donut[k % _donut.length],
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_Donut old) => true;
}
