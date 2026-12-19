import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../util/format.dart';
import '../../util/photos.dart';
import '../video/guide_thumb.dart';
import '../widgets/common.dart';

/// `.soi-app-quick`: the row of shortcut circles under the sky.
class QuickCircles extends StatelessWidget {
  const QuickCircles({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, void Function(BuildContext))>[
      ('Archive', SoiIcons.qArchive, Nav.archive),
      ('Quotes', SoiIcons.qQuotes, Nav.quotes),
      ('Saved', SoiIcons.qSaved, Nav.saved),
      ('Gems', SoiIcons.qGems, Nav.gems),
      ('Topics', SoiIcons.qTopics, (c) => Nav.topics(c)),
      ('Search', SoiIcons.qSearch, Nav.search),
      ('About', SoiIcons.qAbout, Nav.about),
      ('Contact', SoiIcons.qContact, Nav.contact),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: SizedBox(
        height: 98,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (context, i) {
            final it = items[i];
            return Pressable(
              label: it.$1,
              onTap: () => it.$3(context),
              child: SizedBox(
                width: 64,
                child: Column(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: SoiColors.line),
                        boxShadow: const [BoxShadow(color: Color(0x59173A48), blurRadius: 16, offset: Offset(0, 6), spreadRadius: -10)],
                      ),
                      child: Center(child: SoiIcon(it.$2, size: 25, color: SoiColors.teal, stroke: 1.75)),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      it.$1,
                      maxLines: 1,
                      style: jakarta(12, w: FontWeight.w600, c: SoiColors.tealDark),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// "Explore by topic": twelve photo cards, each opens its topic.
class TopicTrail extends StatelessWidget {
  const TopicTrail({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HRow('Explore by topic', link: 'All topics', onLink: () => Nav.topics(context)),
        Bleed(
          height: 170,
          itemCount: topics.length,
          itemBuilder: (context, i) {
            final t = topics[i];
            return Pressable(
              label: t.$1,
              onTap: () => Nav.topics(context, topic: t.$1),
              child: SizedBox(
                width: 128,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Photo(natureAsset(t.$2, small: true), cacheWidth: 384),
                      const Veil(from: .4, alpha: .8),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Text(t.$1, style: cita(16, h: 1.15, c: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// "Continue where you left": the last article read or listened to, with how far you got.
class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.progress});

  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final issue = context.read<Content>().issue(p.slug);
    final left = p.min > 0 ? (p.min * (1 - p.frac)).round().clamp(1, 1 << 20) : 0;
    final line = [p.label, if (left > 0) '$left min left', if (p.t > 0) 'paused at ${mmss(p.t)}'].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      child: Pressable(
        label: 'Continue ${p.title}',
        onTap: () => Nav.issue(context, p.slug, article: p.id, at: p.t),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              Row(
                children: [
                  Cover(slug: p.slug, period: issue?.period ?? '', width: 64, radius: 8),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CONTINUE WHERE YOU LEFT', style: kicker(11, w: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                          p.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: cita(19, w: FontWeight.w700, h: 1.2, c: Colors.white),
                        ),
                        const SizedBox(height: 2),
                        Text(line, maxLines: 2, style: jakarta(12, h: 1.4, c: Colors.white.withValues(alpha: .85))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(color: SoiColors.gold, shape: BoxShape.circle),
                    child: const Center(child: SoiIcon(SoiIcons.play, size: 16, color: SoiColors.tealDark, filled: true)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _Bar(value: p.frac, height: 4, track: Colors.white.withValues(alpha: .2), fill: SoiColors.gold),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.height, required this.track, required this.fill});
  final double value, height;
  final Color track, fill;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: track)),
          FractionallySizedBox(
            widthFactor: value.clamp(0, 1).toDouble(),
            child: ColoredBox(
              color: fill,
              child: SizedBox(height: height),
            ),
          ),
        ],
      ),
    ),
  );
}

/// "Latest issue": the photo card (D1), your progress in it (D2), its articles (D3) and the year's other issues (D4).
class LatestIssue extends StatelessWidget {
  const LatestIssue({super.key, required this.issue, required this.photos});

  final IssueInfo issue;
  final PhotoPicker photos;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final content = context.read<Content>();
    final i = issue;
    final readN = store.readCount(i.slug);
    final p = store.progress;
    final here = p != null && p.slug == i.slug;
    final mins = i.minutes;
    final hero = photos.path('issue${i.slug}'); // D1 first, then the article cards, as the current app picks them
    final artPhotos = [for (var k = 0; k < i.arts.length; k++) photos.path('art${i.arts[k].id}$k', small: true)];
    final same = content.issues.where((x) => x.year == i.year && x.slug != i.slug).toList().reversed.toList();
    final offline = store.offlineIssues.contains(i.slug);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HRow('Latest issue', link: 'All issues', onLink: () => Nav.archive(context)),
        // D1
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          child: Pressable(
            label: 'Open ${i.period}',
            scale: .985,
            onTap: () => Nav.issue(context, i.slug),
            child: SizedBox(
              height: 230,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Photo(hero, cacheWidth: 1200),
                    const Veil(from: .35, alpha: .82),
                    Positioned(
                      left: 18,
                      top: 18,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8))],
                        ),
                        child: Cover(slug: i.slug, period: i.period, width: 66, radius: 4, shadow: false),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Pressable(
                        label: offline ? 'Saved on this phone' : 'Save the recordings on this phone',
                        onTap: () => offline ? toast(context, 'Already on this phone') : Nav.issue(context, i.slug, tab: 'audio'),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: Center(child: SoiIcon(offline ? SoiIcons.fSaveOn : SoiIcons.fSave, size: 20, color: SoiColors.teal, filled: true)),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 18,
                      right: 76,
                      bottom: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.number != null ? 'NEW · ISSUE ${i.number}' : 'NEW', style: kicker(10.5, em: .14)),
                          const SizedBox(height: 4),
                          Text(i.period, style: cita(23, h: 1.15, c: Colors.white)),
                          const SizedBox(height: 4),
                          Text(
                            '${i.articleCount} articles · ${mins > 0 ? '$mins min to read' : 'read & listen'}',
                            style: jakarta(12.5, c: Colors.white.withValues(alpha: .85)),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 14,
                      bottom: 16,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(color: SoiColors.gold, shape: BoxShape.circle),
                        child: const Center(child: SoiIcon(SoiIcons.play, size: 20, color: SoiColors.tealDark, filled: true)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // D2
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: SoiColors.lineSoft),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Bar(value: readN / (i.articleCount < 1 ? 1 : i.articleCount), height: 6, track: SoiColors.track, fill: SoiColors.teal),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$readN of ${i.articleCount} read',
                      style: jakarta(12.5, w: FontWeight.w600, c: SoiColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _PillButton(
                        label: readN > 0 || here ? 'Continue reading' : 'Read & Listen',
                        onTap: () => Nav.issue(context, i.slug, article: here ? p.id : null, at: here ? p.t : null),
                      ),
                    ),
                    if (i.pdf.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      _PillButton(
                        label: 'PDF',
                        outline: true,
                        onTap: () => Nav.pdf(context, i.pdf, title: shortPeriod(i.period)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        // D3
        HRow('New in Issue ${i.number ?? ''}', link: 'Open issue', onLink: () => Nav.issue(context, i.slug)),
        Bleed(
          height: 270,
          itemCount: i.arts.length,
          itemBuilder: (context, k) {
            final a = i.arts[k];
            return Pressable(
              label: a.title,
              onTap: () => Nav.issue(context, i.slug, article: a.id),
              child: SizedBox(
                width: 200,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Photo(artPhotos[k], cacheWidth: 600),
                      const Veil(from: .35, alpha: .85),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((a.kicker.isEmpty ? 'Article' : a.kicker).toUpperCase(), maxLines: 2, style: kicker(9.5, em: .1)),
                            const SizedBox(height: 5),
                            Text(
                              a.title,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: cita(20, h: 1.15, c: Colors.white),
                            ),
                            const SizedBox(height: 5),
                            Text('${a.hasAudio ? 'Listen' : 'Read'} · ${a.minutes} min', style: jakarta(12, c: Colors.white.withValues(alpha: .85))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        // D4
        if (same.isNotEmpty) ...[
          HRow('Earlier in ${i.year}', link: 'All issues', onLink: () => Nav.archive(context)),
          Bleed(
            height: 150,
            itemCount: same.length,
            itemBuilder: (context, k) {
              final x = same[k];
              return Pressable(
                label: x.period,
                onTap: () => Nav.issue(context, x.slug),
                child: SizedBox(
                  width: 120,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // the cover zoomed in (background-size: auto 215%, position 50% 64%)
                        ColoredBox(
                          color: SoiColors.teal,
                          child: Photo(x.cover, scale: 2.15 * 150 / (120 * 1.414), alignment: const Alignment(0, .28), cacheWidth: 400),
                        ),
                        const Veil(from: .45, alpha: .8),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: Text(x.months, style: cita(15, h: 1.15, c: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.onTap, this.outline = false});
  final String label;
  final VoidCallback onTap;
  final bool outline;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    child: Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: outline ? Colors.transparent : SoiColors.teal,
        borderRadius: BorderRadius.circular(99),
        border: outline ? Border.all(color: SoiColors.teal, width: 1.5) : null,
      ),
      child: Text(
        label,
        style: jakarta(13.5, w: FontWeight.w700, c: outline ? SoiColors.teal : Colors.white),
      ),
    ),
  );
}

/// "Your day with SOI": quote, listen, quiz on a dashed path; done steps get a green tick.
class DayPath extends StatelessWidget {
  const DayPath({super.key, required this.issue});

  final IssueInfo issue;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final dk = Store.dayKey();
    final p = store.progress;
    final a0 = issue.arts.isNotEmpty ? issue.arts.first : null;
    final readToday = store.readToday;
    final steps = [
      (store.quoteDay == dk ? 'done' : '', 'QUOTE OF THE DAY', 'Reflect on one thought', '1 min', () => Nav.quotes(context)),
      (
        readToday ? 'done' : (p != null ? 'now' : ''),
        'LISTEN',
        p != null ? p.title : (a0?.title ?? 'The first article'),
        p != null ? 'Continue listening' : '${a0?.minutes ?? 3} min · listen or read',
        () => p != null ? Nav.issue(context, p.slug, article: p.id, at: p.t) : Nav.issue(context, issue.slug, article: a0?.id),
      ),
      (store.quizDay == dk ? 'done' : '', 'QUIZ', 'Ten questions on this issue', '+ gems', () => Nav.issue(context, issue.slug, tab: 'quiz')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HRow('Your day with SOI'),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          child: Stack(
            children: [
              const Positioned(left: 11, top: 18, bottom: 18, child: _DashedLine()),
              Column(
                children: [
                  for (var k = 0; k < steps.length; k++)
                    Padding(
                      padding: EdgeInsets.only(top: k == 0 ? 0 : 12),
                      child: _Step(state: steps[k].$1, small: steps[k].$2, title: steps[k].$3, note: steps[k].$4, onTap: steps[k].$5),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) => const SizedBox(width: 2.5, child: CustomPaint(painter: _DashPainter()));
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFCFCBBB)
      ..strokeWidth = 2.5;
    for (double y = 0; y < size.height; y += 10) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, (y + 5).clamp(0, size.height)), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Step extends StatelessWidget {
  const _Step({required this.state, required this.small, required this.title, required this.note, required this.onTap});
  final String state, small, title, note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = state == 'done', now = state == 'now';
    return Pressable(
      label: '$small: $title${done ? ', done' : ''}',
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 34,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? SoiColors.green
                      : now
                      ? SoiColors.crimson
                      : const Color(0xFFF7F6F0),
                  border: Border.all(
                    color: done
                        ? SoiColors.green
                        : now
                        ? const Color(0xFFF6B3BE)
                        : const Color(0xFFA9A595),
                    width: 2.5,
                  ),
                  boxShadow: now ? const [BoxShadow(color: Color(0x40EA3451), blurRadius: 0, spreadRadius: 4)] : null,
                ),
                child: done ? const Center(child: SoiIcon(SoiIcons.check, size: 14, color: Colors.white, stroke: 3)) : null,
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: SoiColors.lineSoft),
                boxShadow: const [BoxShadow(color: SoiColors.lineSoft, offset: Offset(0, 3))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(small, style: kicker(10, c: SoiColors.olive)),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: cita(17, h: 1.25, c: SoiColors.tealDark),
                  ),
                  const SizedBox(height: 3),
                  Text(note, style: jakarta(12, c: SoiColors.muted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "How to use SOI": the four short guide videos.
class GuideRow extends StatelessWidget {
  const GuideRow({super.key});

  static const guides = [
    ('guide-1-read-along', 'Listen with read-along', '0:40'),
    ('guide-2-offline', 'Save issues for offline', '0:36'),
    ('guide-3-quizzes', 'Earn gems with quizzes', '0:30'),
    ('guide-4-share', 'Share an article', '0:27'),
  ];

  @override
  Widget build(BuildContext context) {
    final seen = context.watch<Store>().videosWatched;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HRow('How to use SOI', link: 'Welcome tour', onLink: () => Nav.welcome(context)),
        Bleed(
          height: 236,
          itemCount: guides.length,
          itemBuilder: (context, k) {
            final g = guides[k];
            final watched = seen.contains(g.$1);
            return Pressable(
              label: '${g.$2}, video ${k + 1} of 4',
              onTap: () => Nav.video(context, g.$1),
              child: SizedBox(
                width: 148,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GuideThumb(name: g.$1),
                      const Veil(from: .62, alpha: .55, color: Color(0xFF0E2530)),
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: const Color(0xB30E2530), borderRadius: BorderRadius.circular(99)),
                          child: Text(
                            '${k + 1} of 4 · ${g.$3}',
                            style: jakarta(10.5, w: FontWeight.w700, c: Colors.white),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(color: SoiColors.gold, shape: BoxShape.circle),
                          child: const Center(child: SoiIcon(SoiIcons.play, size: 12, color: SoiColors.teal, filled: true)),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(g.$2, style: cita(16, h: 1.2, c: Colors.white)),
                            if (watched) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Watched ✓',
                                style: jakarta(11, w: FontWeight.w600, c: SoiColors.gold),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
