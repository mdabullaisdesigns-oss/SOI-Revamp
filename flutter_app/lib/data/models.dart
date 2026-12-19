/// Plain data read from the website build (issues.json, assets/articles.json, assets/quotes.json).
library;

import '../app/config.dart';

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/// "November–December 2026" -> "Nov–Dec 2026", as the current app's short().
String shortPeriod(String p) => p.replaceAllMapped(RegExp(_months.join('|')), (m) => m[0]!.substring(0, 3));

/// One article line of issues.json: [id, title, kicker, minutes, hasAudio].
class ArticleRef {
  const ArticleRef(this.id, this.title, this.kicker, this.minutes, this.hasAudio);
  final String id, title, kicker;
  final int minutes;
  final bool hasAudio;

  factory ArticleRef.fromJson(List<dynamic> a) =>
      ArticleRef(a[0] as String, a[1] as String, (a[2] ?? '') as String, (a[3] as num?)?.toInt() ?? 0, (a[4] ?? 0) == 1 || a[4] == true);
}

class IssueInfo {
  const IssueInfo({
    required this.slug,
    required this.number,
    required this.period,
    required this.year,
    required this.articleCount,
    required this.audioCount,
    required this.quiz,
    required this.arts,
    required this.line,
    required this.pdf,
    required this.bytes,
    required this.version,
  });

  final String slug, period, line, pdf, version;
  final int? number;
  final int year, articleCount, audioCount, bytes;
  final bool quiz;
  final List<ArticleRef> arts;

  int get minutes => arts.fold(0, (t, a) => t + a.minutes);

  /// "Issue 133 · Nov–Dec 2026" (lab() in the current app)
  String get label => (number != null ? 'Issue $number · ' : '') + shortPeriod(period);

  /// The period without the year: "November–December"
  String get months => period.replaceAll(RegExp(r'\s*\d{4}$'), '');

  String get cover => 'assets/covers/$slug.webp';

  factory IssueInfo.fromJson(Map<String, dynamic> j) => IssueInfo(
    slug: j['slug'] as String,
    number: (j['number'] as num?)?.toInt(),
    period: (j['period'] ?? '') as String,
    year: (j['year'] as num).toInt(),
    articleCount: (j['articles'] as num?)?.toInt() ?? 0,
    audioCount: (j['audio'] as num?)?.toInt() ?? 0,
    quiz: j['quiz'] == true,
    arts: ((j['arts'] ?? const []) as List).map((a) => ArticleRef.fromJson(a as List)).toList(),
    line: (j['line'] ?? '') as String,
    pdf: SoiConfig.abs((j['pdf'] ?? '') as String),
    bytes: (j['bytes'] as num?)?.toInt() ?? 0,
    version: (j['v'] ?? '') as String,
  );
}

/// One line of assets/articles.json "a": [slug, id, title, minutes, topics].
class ArticleIndex {
  const ArticleIndex(this.slug, this.id, this.title, this.minutes, this.topics);
  final String slug, id, title;
  final int minutes;
  final List<String> topics;

  factory ArticleIndex.fromJson(List<dynamic> a) =>
      ArticleIndex(a[0] as String, a[1] as String, a[2] as String, (a[3] as num?)?.toInt() ?? 0, ((a[4] ?? const []) as List).cast<String>());
}

class Quote {
  const Quote({
    required this.text,
    required this.slug,
    required this.number,
    required this.period,
    required this.articleId,
    required this.articleTitle,
    required this.kind,
    required this.by,
    required this.hadith,
    required this.ref,
    required this.year,
    required this.topics,
    required this.audio,
    required this.a0,
    required this.a1,
  });

  final String text, slug, period, articleId, articleTitle, kind, by, hadith, ref, audio;
  final int? number;
  final int year;
  final List<String> topics;
  final double a0, a1;

  /// the key the current app uses to remember a saved quote
  String get key => '$slug|$articleId|${text.length}|${text.substring(0, text.length < 24 ? text.length : 24)}';

  factory Quote.fromJson(Map<String, dynamic> j) => Quote(
    text: (j['t'] ?? '') as String,
    slug: (j['s'] ?? '') as String,
    number: (j['n'] as num?)?.toInt(),
    period: (j['p'] ?? '') as String,
    articleId: (j['a'] ?? '') as String,
    articleTitle: (j['at'] ?? '') as String,
    kind: (j['k'] ?? '') as String,
    by: (j['by'] ?? '') as String,
    hadith: (j['hd'] ?? '') as String,
    ref: (j['ref'] ?? '') as String,
    year: (j['y'] as num?)?.toInt() ?? 0,
    topics: ((j['tp'] ?? const []) as List).cast<String>(),
    audio: SoiConfig.abs((j['au'] ?? '') as String),
    a0: (j['a0'] as num?)?.toDouble() ?? 0,
    a1: (j['a1'] as num?)?.toDouble() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    't': text,
    's': slug,
    'n': number,
    'p': period,
    'a': articleId,
    'at': articleTitle,
    'k': kind,
    'by': by,
    'hd': hadith,
    'ref': ref,
    'y': year,
    'tp': topics,
    'au': audio,
    'a0': a0,
    'a1': a1,
  };
}

/// "Continue where you left": the last article read or listened to.
class Progress {
  const Progress({required this.slug, required this.id, required this.title, required this.label, this.t = 0, this.dur = 0, this.frac = 0, this.min = 0});
  final String slug, id, title, label;
  final double t, dur, frac;
  final int min;

  factory Progress.fromJson(Map<String, dynamic> j) => Progress(
    slug: (j['slug'] ?? '') as String,
    id: (j['id'] ?? '') as String,
    title: (j['title'] ?? '') as String,
    label: (j['label'] ?? '') as String,
    t: (j['t'] as num?)?.toDouble() ?? 0,
    dur: (j['dur'] as num?)?.toDouble() ?? 0,
    frac: (j['frac'] as num?)?.toDouble() ?? 0,
    min: (j['min'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {'slug': slug, 'id': id, 'title': title, 'label': label, 't': t, 'dur': dur, 'frac': frac, 'min': min};
}

/// A Quran verse quoted in an article (assets/quran.json "v": [slug, articleId, "41:34", text]).
class QuranVerse {
  const QuranVerse(this.slug, this.articleId, this.ref, this.text);
  final String slug, articleId, ref, text;

  factory QuranVerse.fromJson(List<dynamic> v) => QuranVerse(v[0] as String, v[1] as String, v[2] as String, v[3] as String);
}
