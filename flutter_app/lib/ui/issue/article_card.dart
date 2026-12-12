/// One article on the issue page: its card (number, kicker, title, minutes, progress) that opens in place
/// to show the listening card, the text and what comes next.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/icons.dart';
import '../../app/theme.dart';
import '../../audio/engine.dart';
import '../../audio/sheets.dart';
import '../../data/issue.dart';
import '../../data/store.dart';
import '../../util/format.dart';
import '../widgets/common.dart';
import '../widgets/controls.dart';
import 'download_ui.dart';
import 'reader.dart';

const listBg = Color(0xFFEFEEE6);
const _numColor = Color(0xFFC9C2A0);
const _iconBg = Color(0xFFEEF3F4);

/// how far an article has been read or heard (0..1), and whether it is finished
(double, bool) articleState(Store store, AudioEngine e, String slug, Article a) {
  final f = store.artFrac(slug)[a.id] ?? 0;
  final p = store.progress;
  final ff = f > 0 ? f : (p != null && p.slug == slug && p.id == a.id ? p.frac : 0.0);
  return (ff, store.isRead(slug, a.id) || ff >= .97);
}

/// "🎧 3 min · 42%" with the thin bar under it, or "✓ Finished"
class ArticleLine extends StatelessWidget {
  const ArticleLine({super.key, required this.issue, required this.article, this.barRight = 0});

  final IssueData issue;
  final Article article;
  final double barRight;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final e = context.read<AudioEngine>();
    return ListenableBuilder(
      listenable: e,
      builder: (context, _) {
        final current = e.isCurrent(issue.slug, article.id);
        Widget build(double f, bool done) {
          final m = article.hasAudio ? article.listenMin : (int.tryParse(article.readMin.replaceAll(RegExp(r'\D'), '')) ?? 0);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (done) ...[
                    const SoiIcon(SoiIcons.check, size: 15, color: SoiColors.green, stroke: 2.4),
                    const SizedBox(width: 5),
                    Text(
                      'Finished',
                      style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.green),
                    ),
                  ] else ...[
                    SoiIcon(article.hasAudio ? SoiIcons.headphones : SoiIcons.book, size: 15, color: SoiColors.muted, stroke: 1.9),
                    const SizedBox(width: 6),
                    Text(
                      '${m > 0 ? '$m min' : ''}${f > 0.005 ? ' · ${(f * 100).round()}%' : ''}',
                      style: jakarta(12.5, w: FontWeight.w500, c: SoiColors.muted),
                    ),
                  ],
                  if (article.hasAudio) SavedMark(url: article.audio),
                ],
              ),
              const SizedBox(height: 7),
              Padding(
                padding: EdgeInsets.only(right: barRight),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Stack(
                    children: [
                      Container(height: 3, color: SoiColors.track),
                      FractionallySizedBox(
                        widthFactor: done ? 1 : f.clamp(0.0, 1.0),
                        child: Container(height: 3, color: done ? SoiColors.green : SoiColors.gold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        final (f, done) = articleState(store, e, issue.slug, article);
        if (!current || done) return build(f, done);
        return ValueListenableBuilder<Duration>(valueListenable: e.position, builder: (context, _, _) => build(math.max(f, e.fraction), false));
      },
    );
  }
}

/// The card: closed it is one row; open it holds the whole article.
class ArticleCard extends StatelessWidget {
  const ArticleCard({
    super.key,
    required this.issue,
    required this.article,
    required this.open,
    required this.onToggle,
    required this.index,
    required this.endKey,
    required this.onNext,
    required this.onAll,
    required this.onQuiz,
    required this.onPdf,
    required this.onSentence,
  });

  final IssueData issue;
  final Article article;
  final bool open;
  final VoidCallback onToggle, onAll, onQuiz, onPdf;
  final VoidCallback? onNext;
  final SentenceIndex index;
  final GlobalKey endKey;
  final ValueChanged<int> onSentence;

  @override
  Widget build(BuildContext context) {
    final a = article;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [const BoxShadow(color: Color(0x8C12323E), blurRadius: 28, offset: Offset(0, 14), spreadRadius: -18)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            label: '${a.title}, ${open ? 'close' : 'open'}',
            scale: open ? 1 : .985,
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(21, 17, 16, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 49,
                    child: Text(a.num, style: cita(30, h: 1.05, c: _numColor)),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (a.kicker.isNotEmpty) ...[
                          Text(
                            a.kicker.toUpperCase(),
                            style: kicker(10, c: SoiColors.olive, em: .1),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          a.title,
                          style: cita(17.5, w: FontWeight.w700, h: 1.2, c: SoiColors.tealDark),
                        ),
                        const SizedBox(height: 7),
                        ArticleLine(issue: issue, article: a, barRight: 6),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 22),
                    child: AnimatedRotation(
                      turns: open ? .5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: const SoiIcon(SoiIcons.chevDown, size: 22, color: SoiColors.tealDark, stroke: 2),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (open)
            _Body(issue: issue, article: a, index: index, endKey: endKey, onNext: onNext, onAll: onAll, onQuiz: onQuiz, onPdf: onPdf, onSentence: onSentence),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.issue,
    required this.article,
    required this.index,
    required this.endKey,
    required this.onNext,
    required this.onAll,
    required this.onQuiz,
    required this.onPdf,
    required this.onSentence,
  });

  final IssueData issue;
  final Article article;
  final SentenceIndex index;
  final GlobalKey endKey;
  final VoidCallback? onNext;
  final VoidCallback onAll, onQuiz, onPdf;
  final ValueChanged<int> onSentence;

  @override
  Widget build(BuildContext context) {
    final a = article;
    final readAlong = context.select<Store, bool>((s) => s.readAlong);
    final e = context.read<AudioEngine>();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 8), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (a.author.isNotEmpty || a.readMin.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 22, bottom: 14),
                child: Text(
                  [a.author, a.readMin].where((x) => x.isNotEmpty).join('    '),
                  style: jakarta(12.5, w: FontWeight.w500, c: const Color(0xFF5E6E74)),
                ),
              ),
            if (a.hasAudio) ...[ListenCard(issue: issue, article: a), const SizedBox(height: 30)] else const SizedBox(height: 12),
            ListenableBuilder(
              listenable: e,
              builder: (context, _) {
                final mine = e.isCurrent(issue.slug, a.id);
                return Reader(
                  article: a,
                  index: index,
                  sentence: mine && readAlong ? e.sentence : null,
                  onSentence: a.hasAudio && a.starts.isNotEmpty ? onSentence : null,
                );
              },
            ),
            EndBox(key: endKey, issue: issue, article: a, onNext: onNext, onAll: onAll, onQuiz: onQuiz, onPdf: onPdf),
          ],
        ),
      ),
    );
  }
}

/// The listening card inside an open article: sound wave, back 10 / play / forward 10, and Read along,
/// Speed and Sleep.
class ListenCard extends StatelessWidget {
  const ListenCard({super.key, required this.issue, required this.article});
  final IssueData issue;
  final Article article;

  @override
  Widget build(BuildContext context) {
    final e = context.read<AudioEngine>();
    final store = context.watch<Store>();
    final a = article;
    return ListenableBuilder(
      listenable: e,
      builder: (context, _) {
        final mine = e.isCurrent(issue.slug, a.id);
        final playing = mine && e.playing;
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: SoiColors.lineSoft),
            boxShadow: const [BoxShadow(color: Color(0x1F12323E), blurRadius: 24, offset: Offset(0, 10), spreadRadius: -14)],
          ),
          child: Column(
            children: [
              ValueListenableBuilder<Duration>(
                valueListenable: e.position,
                builder: (context, _, _) => _Wave(seed: a.id.length, played: mine ? e.fraction : (store.artFrac(issue.slug)[a.id] ?? 0)),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SkipBtn(forward: false, onTap: () => mine ? e.skip(-10) : e.playArticle(issue, a)),
                  const SizedBox(width: 30),
                  PlayBtn(playing: playing, loading: mine && e.loading, onTap: () => mine ? e.toggle() : e.playArticle(issue, a)),
                  const SizedBox(width: 30),
                  SkipBtn(forward: true, onTap: () => mine ? e.skip(10) : e.playArticle(issue, a, at: 10)),
                ],
              ),
              const SizedBox(height: 8),
              if (mine && e.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    e.error!,
                    textAlign: TextAlign.center,
                    style: jakarta(12.5, w: FontWeight.w600, c: SoiColors.crimson, h: 1.4),
                  ),
                )
              else
                ValueListenableBuilder<Duration>(
                  valueListenable: e.position,
                  builder: (context, pos, _) => Text(
                    mine && (pos > Duration.zero || e.playing)
                        ? '${mmss(pos.inMilliseconds / 1000)} / ${mmss(e.duration.inMilliseconds / 1000)}'
                        : '${a.listenMin} min to listen',
                    style: jakarta(13, w: FontWeight.w500, c: SoiColors.muted),
                  ),
                ),
              const SizedBox(height: 14),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    _Chip(
                      icon: SoiIcons.lines,
                      label: 'Read along',
                      on: store.readAlong,
                      onTap: () {
                        final on = !store.readAlong;
                        store.readAlong = on;
                        toast(context, on ? 'Read along on: the page follows the voice' : 'Read along off');
                        if (on && !mine) e.playArticle(issue, a);
                      },
                    ),
                    const SizedBox(width: 8),
                    _Chip(bold: rateLabel(e.rate), label: 'Speed', onTap: () => showSpeedSheet(context, e)),
                    const SizedBox(width: 8),
                    _Chip(icon: SoiIcons.timer, label: 'Sleep', on: e.sleep != Sleep.off, onTap: () => showSleepSheet(context, e)),
                    const SizedBox(width: 8),
                    DownloadChip(issue: issue, article: a),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap, this.icon, this.bold, this.on = false});
  final String label;
  final String? icon, bold;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = on ? Colors.white : SoiColors.tealDark;
    return Pressable(
      label: label,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(color: on ? SoiColors.teal : SoiColors.sheet, borderRadius: BorderRadius.circular(99)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[SoiIcon(icon!, size: 17, color: on ? SoiColors.gold : SoiColors.tealDark, stroke: 2), const SizedBox(width: 7)],
            if (bold != null) ...[
              Text(
                bold!,
                style: jakarta(13, w: FontWeight.w800, c: fg),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: jakarta(13, w: FontWeight.w700, c: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// 32 bars, the same shape as the current app's wave for this article; the part already heard is teal.
class _Wave extends StatelessWidget {
  const _Wave({required this.seed, required this.played});
  final int seed;
  final double played;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var k = 0; k < 32; k++)
            Container(
              width: 3,
              height: 7 + (24 * (math.sin(k * 1.3 + seed) * math.cos(k * .5)).abs()).roundToDouble(),
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              decoration: BoxDecoration(color: k / 32 < played ? SoiColors.teal : const Color(0xFFE9E4CC), borderRadius: BorderRadius.circular(2)),
            ),
        ],
      ),
    );
  }
}

/// "You reached the end of this article", the next article, and Quiz · PDF · All articles.
class EndBox extends StatelessWidget {
  const EndBox({super.key, required this.issue, required this.article, required this.onNext, required this.onAll, required this.onQuiz, required this.onPdf});

  final IssueData issue;
  final Article article;
  final VoidCallback? onNext;
  final VoidCallback onAll, onQuiz, onPdf;

  @override
  Widget build(BuildContext context) {
    final i = article.index;
    final next = i + 1 < issue.articles.length ? issue.articles[i + 1] : null;
    return Container(
      margin: const EdgeInsets.only(top: 22),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F1EA),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SoiColors.lineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SoiIcon(SoiIcons.check, size: 16, color: SoiColors.olive, stroke: 2.4),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'You reached the end of this article',
                  style: jakarta(13.5, w: FontWeight.w700, c: SoiColors.olive),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (next != null)
            Pressable(
              label: 'Next article, ${next.title}',
              onTap: onNext,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
                decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(18)),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('NEXT ARTICLE · ${next.num}', style: kicker(11, c: SoiColors.gold, em: .12)),
                          const SizedBox(height: 4),
                          Text(
                            next.title,
                            style: cita(18, w: FontWeight.w700, h: 1.2, c: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: SoiColors.gold, shape: BoxShape.circle),
                      child: const SoiIcon(SoiIcons.chevRight, size: 18, color: SoiColors.tealDark, stroke: 2.4),
                    ),
                  ],
                ),
              ),
            )
          else
            Text(
              'That was the last article of this issue.',
              textAlign: TextAlign.center,
              style: cita(17, c: SoiColors.tealDark, style: FontStyle.italic),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Tile(icon: SoiIcons.quiz, label: 'Take the quiz', onTap: onQuiz),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Tile(icon: SoiIcons.pdf, label: 'Read the PDF', onTap: onPdf),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Tile(icon: SoiIcons.listAll, label: 'All articles', onTap: onAll),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.onTap});
  final String icon, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    child: Container(
      height: 84,
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SoiColors.lineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: _iconBg, borderRadius: BorderRadius.circular(10)),
            child: SoiIcon(icon, size: 18, color: SoiColors.teal, stroke: 2),
          ),
          const Spacer(),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.tealDark),
          ),
        ],
      ),
    ),
  );
}

/// A row of the "Audio only" list.
class AudioRow extends StatelessWidget {
  const AudioRow({super.key, required this.issue, required this.article, required this.onOpen});
  final IssueData issue;
  final Article article;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final e = context.read<AudioEngine>();
    final a = article;
    return Pressable(
      label: 'Listen to ${a.title}',
      scale: .985,
      onTap: onOpen,
      child: Container(
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x8C12323E), blurRadius: 28, offset: Offset(0, 14), spreadRadius: -18)],
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(a.num, style: cita(30, h: 1.05, c: _numColor)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (a.kicker.isNotEmpty) ...[
                    Text(
                      a.kicker.toUpperCase(),
                      style: kicker(10, c: SoiColors.olive, em: .1),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(a.title, style: cita(17, h: 1.25, c: SoiColors.tealDark)),
                  const SizedBox(height: 7),
                  ArticleLine(issue: issue, article: a),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ListenableBuilder(
              listenable: e,
              builder: (context, _) {
                final mine = e.isCurrent(issue.slug, a.id);
                return PlayBtn(size: 42, playing: mine && e.playing, loading: mine && e.loading, onTap: () => mine ? e.toggle() : e.playArticle(issue, a));
              },
            ),
          ],
        ),
      ),
    );
  }
}
