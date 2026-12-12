import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/config.dart';
import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../audio/engine.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../util/photos.dart';
import '../../util/quote_image.dart';
import '../widgets/common.dart';

/// Quote of the day, the same quote the website shows today (quoteOfDay() in site/site.js).
Quote? quoteOfDay(List<Quote> all, DateTime now) {
  final p = all.where((q) => q.text.length < 220).toList();
  if (p.isEmpty) return null;
  final day = (now.millisecondsSinceEpoch / 864e5 + now.timeZoneOffset.inMinutes / 1440).floor();
  return p[(day * 7919) % p.length];
}

/// the photo behind a quote: the same one on the website, the app and the shared picture
String? quotePhoto(Quote q, List<String> photos) =>
    photos.isEmpty ? null : assetForWebPath(photos[jsHash('${q.slug}${q.articleId}${q.text.length}', seed: 0) % photos.length]);

String quoteCopyText(Quote q) =>
    '“${q.text}”\n— ${q.hadith == 'saying' ? 'Prophet Muhammad ﷺ${q.ref.isNotEmpty ? ' (${q.ref})' : ''}\nShared from Spirit of Islam · ' : 'Spirit of Islam Magazine · '}spiritofislam.co.in';

Future<void> shareQuote(BuildContext context, Quote q, String? photo) async {
  final png = await quotePicture(q, photo);
  final text = quoteCopyText(q).replaceAll('spiritofislam.co.in', 'https://spiritofislam.co.in/quotes/');
  if (png == null) {
    await SharePlus.instance.share(ShareParams(text: text));
    return;
  }
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/spirit-of-islam-quote.png');
  await f.writeAsBytes(png, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(f.path, mimeType: 'image/png')],
      text: text,
    ),
  );
}

class QuoteSpot extends StatefulWidget {
  const QuoteSpot({super.key, required this.now});
  final DateTime now;

  @override
  State<QuoteSpot> createState() => _QuoteSpotState();
}

class _QuoteSpotState extends State<QuoteSpot> {
  Quote? shown; // set by "Another quote"
  int turns = 0;

  @override
  Widget build(BuildContext context) {
    final content = context.watch<Content>();
    final store = context.watch<Store>();
    final q = shown ?? quoteOfDay(content.quotes, widget.now);
    if (q == null) return const SizedBox.shrink();
    final photo = quotePhoto(q, content.quotePhotos);
    final veil = (.3 + q.text.length / 700).clamp(0, .72).toDouble();
    final saved = store.hasQuote(q);

    void another() {
      final p = content.quotes.where((x) => x.text.length < 220).toList();
      setState(() {
        turns++;
        shown = p[(DateTime.now().microsecondsSinceEpoch) % p.length];
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HRow('Quote of the day', link: 'All quotes →', onLink: () => Nav.quotes(context)),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              child: Stack(
                key: ValueKey(q.text),
                children: [
                  Positioned.fill(child: photo == null ? const ColoredBox(color: SoiColors.teal) : Photo(photo, cacheWidth: 1000)),
                  Positioned.fill(
                    child: ColoredBox(color: Colors.black.withValues(alpha: veil)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 66, 22, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 14),
                        const SoiIcon(SoiIcons.quoteMark, size: 40, color: SoiColors.gold, stroke: 1.5),
                        const SizedBox(height: 8),
                        if (q.hadith == 'saying' || q.hadith == 'has') ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: SoiColors.gold.withValues(alpha: .2),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: SoiColors.gold.withValues(alpha: .55)),
                            ),
                            child: Text(
                              q.hadith == 'saying' ? 'Saying of the Prophet ﷺ' : 'Includes a saying of the Prophet ﷺ',
                              style: jakarta(11.5, w: FontWeight.w700, c: SoiColors.gold, ls: 11.5 * .06),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Padding(
                          padding: const EdgeInsets.only(right: 48),
                          child: Text(
                            q.text,
                            style: cita(23.2, w: FontWeight.w700, h: 1.3, c: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (q.hadith == 'saying')
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '— Prophet Muhammad ﷺ',
                                    style: cita(18.4, c: Colors.white),
                                  ),
                                  if (q.ref.isNotEmpty)
                                    TextSpan(
                                      text: ' (${q.ref})',
                                      style: jakarta(12.8, c: Colors.white.withValues(alpha: .8)),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        GestureDetector(
                          onTap: () => Nav.issue(context, q.slug, article: q.articleId),
                          child: Text.rich(
                            TextSpan(
                              style: jakarta(13.8, h: 1.45, c: Colors.white.withValues(alpha: .82)),
                              children: [
                                if (q.hadith == 'saying') const TextSpan(text: 'Quoted in '),
                                if (q.hadith != 'saying' && q.by.isNotEmpty) TextSpan(text: '${q.by} · '),
                                TextSpan(
                                  text: q.articleTitle,
                                  style: jakarta(13.8, w: FontWeight.w700, c: SoiColors.gold),
                                ),
                                TextSpan(text: ' · Issue ${q.number ?? ''}${q.period.isNotEmpty ? ', ${q.period}' : ''}'),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        ValueListenableBuilder<String?>(
                          valueListenable: context.read<AudioEngine>().clip,
                          builder: (context, clip, _) => _Actions(
                            quote: q,
                            listening: clip == 'quote:${q.text.hashCode}',
                            saved: saved,
                            onSave: () async {
                              final s = await store.toggleQuote(q);
                              if (context.mounted) toast(context, s ? 'Saved to this device' : 'Removed from Saved');
                            },
                            onCopy: () async {
                              await Clipboard.setData(ClipboardData(text: quoteCopyText(q)));
                              if (context.mounted) toast(context, 'Copied');
                            },
                            onShare: () => shareQuote(context, q, photo),
                            onListen: () async {
                              final e = context.read<AudioEngine>();
                              final url = q.audio.startsWith('http') ? q.audio : '${SoiConfig.site}${q.audio}';
                              try {
                                await e.playClip('quote:${q.text.hashCode}', url, from: q.a0, to: q.a1);
                              } catch (_) {
                                if (context.mounted) toast(context, 'Audio needs internet');
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: _Another(turns: turns, onTap: another),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Another extends StatelessWidget {
  const _Another({required this.turns, required this.onTap});
  final int turns;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: 'Show another quote',
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 38,
            padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Colors.white.withValues(alpha: .3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedRotation(
                  turns: turns.toDouble(),
                  duration: const Duration(milliseconds: 600),
                  curve: const Cubic(.2, .7, .2, 1),
                  child: const SoiIcon(SoiIcons.fRand, size: 19, color: Colors.white, filled: true),
                ),
                const SizedBox(width: 7),
                Text(
                  'Another quote',
                  style: jakarta(13, w: FontWeight.w700, c: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.quote,
    required this.listening,
    required this.saved,
    required this.onSave,
    required this.onCopy,
    required this.onShare,
    required this.onListen,
  });
  final Quote quote;
  final bool saved;
  final VoidCallback onSave, onCopy, onShare, onListen;
  final bool listening;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      if (quote.audio.isNotEmpty) _Btn(icon: listening ? SoiIcons.fStop : SoiIcons.fListen, label: listening ? 'Stop' : 'Listen', gold: true, onTap: onListen),
      _Btn(icon: SoiIcons.fShare, label: 'Share', onTap: onShare),
      _Btn(icon: SoiIcons.fCopy, label: 'Copy', onTap: onCopy),
      _Btn(icon: saved ? SoiIcons.fSaveOn : SoiIcons.fSave, label: saved ? 'Saved' : 'Save', on: saved, onTap: onSave),
    ];
    // a grid of three: Listen, Share, Copy on the first row, Save under them
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 3) {
      final row = items.sublist(i, i + 3 > items.length ? items.length : i + 3);
      rows.add(
        Row(
          children: [
            for (var k = 0; k < 3; k++) ...[if (k > 0) const SizedBox(width: 10), Expanded(child: k < row.length ? row[k] : const SizedBox())],
          ],
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: rows[i],
          ),
      ],
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn({required this.icon, required this.label, required this.onTap, this.gold = false, this.on = false});
  final String icon, label;
  final VoidCallback onTap;
  final bool gold, on;

  @override
  Widget build(BuildContext context) {
    final bg = gold
        ? SoiColors.gold
        : on
        ? SoiColors.teal
        : Colors.transparent;
    final fg = gold ? SoiColors.tealDark : Colors.white;
    return Semantics(
      toggled: label == 'Save' || label == 'Saved' ? on : null,
      child: Pressable(
        label: label,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: gold
                  ? SoiColors.gold
                  : on
                  ? SoiColors.teal
                  : Colors.white.withValues(alpha: .55),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SoiIcon(icon, size: 17, color: fg, filled: true),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: jakarta(13, w: FontWeight.w600, c: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
