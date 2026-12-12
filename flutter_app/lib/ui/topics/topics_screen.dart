/// Topics: a photo card for each topic, and each topic's articles, newest first (experience.js topics()).
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../audio/listening_bar.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../util/photos.dart';
import '../widgets/common.dart';
import '../widgets/light_bar.dart';

/// how many articles each topic has
Map<String, int> topicCounts(List<ArticleIndex> all) {
  final c = <String, int>{};
  for (final a in all) {
    for (final t in a.topics) {
      c[t] = (c[t] ?? 0) + 1;
    }
  }
  return c;
}

class TopicsScreen extends StatelessWidget {
  const TopicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final content = context.watch<Content>();
    final counts = topicCounts(content.articles);
    final top = MediaQuery.paddingOf(context).top;
    return darkStatus(
      Scaffold(
        backgroundColor: SoiColors.sheet,
        body: Stack(
          children: [
            CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              slivers: [
                SliverToBoxAdapter(child: SizedBox(height: top + 56)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  sliver: SliverToBoxAdapter(
                    child: Text('Every article of every issue, gathered by what it is about.', style: jakarta(14, h: 1.5, c: SoiColors.muted)),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 200,
                    ),
                    itemCount: topics.length,
                    itemBuilder: (context, i) {
                      final (name, photo) = topics[i];
                      final n = counts[name] ?? 0;
                      return Pressable(
                        label: '$name, $n articles',
                        onTap: () => Nav.topics(context, topic: name),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Photo(natureAsset(photo, small: true), cacheWidth: 520),
                              const Veil(from: .35, alpha: .82),
                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name, style: cita(19, h: 1.15, c: Colors.white)),
                                    const SizedBox(height: 3),
                                    Text(
                                      '$n articles',
                                      style: jakarta(12, w: FontWeight.w600, c: Colors.white.withValues(alpha: .85)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: BarSpace(extra: 24)),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LightBar(title: 'Topics', serif: true, line: false, color: SoiColors.sheet, onBack: () => Navigator.of(context).maybePop()),
            ),
          ],
        ),
      ),
    );
  }
}

/// One topic: its photo, then its articles newest first, 30 at a time.
class TopicPage extends StatefulWidget {
  const TopicPage({super.key, required this.topic});
  final String topic;

  @override
  State<TopicPage> createState() => _TopicPageState();
}

class _TopicPageState extends State<TopicPage> {
  int _shown = 30;
  final _scroll = ScrollController();
  final _bar = ValueNotifier<bool>(false);
  double _barAt = 300;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _bar.value = _scroll.offset > _barAt);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _bar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = context.watch<Content>();
    final store = context.watch<Store>();
    final photo = topics.firstWhere((t) => t.$1 == widget.topic, orElse: () => (widget.topic, 'n04')).$2;
    final list = content.articles.where((a) => a.topics.contains(widget.topic)).toList().reversed.toList();
    final shown = list.take(_shown).toList();
    final mq = MediaQuery.of(context);
    final heroH = (mq.size.height * .46).clamp(300.0, 520.0);
    _barAt = heroH - mq.padding.top - 56;
    return Scaffold(
      backgroundColor: SoiColors.sheet,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: heroH,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Photo(natureAsset(photo), cacheWidth: 1200),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: -1,
                        height: 41,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: SoiColors.sheet,
                            borderRadius: BorderRadius.vertical(top: Radius.elliptical(400, 40)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TOPIC', style: kicker(11, c: SoiColors.olive, em: .14)),
                      const SizedBox(height: 4),
                      Semantics(
                        header: true,
                        child: Text(widget.topic, style: cita(32, h: 1.1, c: SoiColors.tealDark)),
                      ),
                      const SizedBox(height: 4),
                      Text('${list.length} articles, newest first', style: jakarta(13, c: SoiColors.muted)),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final a = shown[i];
                    return ArticleRow(article: a, period: content.issueIndex[a.slug]?.$1 ?? '', read: store.isRead(a.slug, a.id));
                  },
                ),
              ),
              if (list.length > _shown)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Pressable(
                      label: 'Show more',
                      onTap: () => setState(() => _shown += 30),
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(14)),
                        child: Text(
                          'Show more',
                          style: jakarta(14, w: FontWeight.w700, c: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: BarSpace(extra: 24)),
            ],
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _bar,
            builder: (context, on, _) => Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: (on ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light).copyWith(statusBarColor: Colors.transparent),
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: on ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: LightBar(title: widget.topic, color: SoiColors.sheet),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            top: mq.padding.top + 7,
            child: Row(
              children: [
                RoundButton(icon: SoiIcons.chevLeft, label: 'All topics', onTap: () => Navigator.of(context).maybePop()),
                const Spacer(),
                RoundButton(
                  icon: SoiIcons.close,
                  label: 'Close',
                  onTap: () => Navigator.of(context).popUntil((r) => r.settings.name != 'topic' && r.settings.name != 'topics'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A white round button over a photo (`.soi-x-wbtn`).
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.label, required this.onTap});
  final String icon, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Color(0x3312323E), blurRadius: 14, offset: Offset(0, 4), spreadRadius: -6)],
        ),
        child: SoiIcon(icon, size: 20, color: SoiColors.tealDark, stroke: 2),
      ),
    );
  }
}

/// An article in a list: its issue's cover, title, "issue · N min", and a tick once read. Opens the article.
class ArticleRow extends StatelessWidget {
  const ArticleRow({super.key, required this.article, required this.period, required this.read, this.trailing});
  final ArticleIndex article;
  final String period;
  final bool read;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: article.title,
      scale: .985,
      onTap: () => Nav.issue(context, article.slug, article: article.id),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: SoiColors.lineSoft, offset: Offset(0, 1))],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                width: 40,
                height: 56,
                child: Image.asset(
                  'assets/covers/${article.slug}.webp',
                  fit: BoxFit.cover,
                  cacheWidth: 120,
                  errorBuilder: (_, _, _) => const ColoredBox(color: SoiColors.teal),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(article.title, style: cita(16, h: 1.25, c: SoiColors.tealDark)),
                  const SizedBox(height: 2),
                  Text(
                    [if (period.isNotEmpty) period, if (article.minutes > 0) '${article.minutes} min'].join(' · '),
                    style: jakarta(11.5, w: FontWeight.w500, c: SoiColors.muted),
                  ),
                ],
              ),
            ),
            if (read) ...[const SizedBox(width: 8), const SoiIcon(SoiIcons.check, size: 18, color: SoiColors.green, stroke: 3)],
            ?trailing,
          ],
        ),
      ),
    );
  }
}
