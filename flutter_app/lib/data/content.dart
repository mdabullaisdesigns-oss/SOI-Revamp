import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';

/// Everything the app reads: the issue list, the article index and the quotes. All of it ships inside
/// the app (copied from the website build by tool/sync_content.py), so the app works with no internet.
class Content extends ChangeNotifier {
  Content({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  bool ready = false;
  List<IssueInfo> issues = const []; // oldest first, as issues.json
  List<ArticleIndex> articles = const [];
  Map<String, (String, int?, int)> issueIndex = const {}; // slug -> (period, number, count) from articles.json
  List<Quote> quotes = const [];
  List<String> quotePhotos = const [];
  List<String> quoteTopics = const [];

  Future<List<QuranVerse>>? _quran;

  /// the verses for Search, read the first time Search needs them
  Future<List<QuranVerse>> quran() => _quran ??= _bundle.loadString('assets/content/quran.json').then((raw) => compute(_parseQuran, raw));

  IssueInfo? get latest => issues.isEmpty ? null : issues.last;

  IssueInfo? issue(String slug) {
    for (final i in issues) {
      if (i.slug == slug) return i;
    }
    return null;
  }

  Future<void> load() async {
    final raw = await Future.wait([
      _bundle.loadString('assets/content/issues.json'),
      _bundle.loadString('assets/content/articles.json'),
      _bundle.loadString('assets/content/quotes.json'),
    ]);
    final parsed = await compute(_parse, raw);
    issues = parsed.$1;
    articles = parsed.$2;
    issueIndex = parsed.$3;
    quotes = parsed.$4;
    quotePhotos = parsed.$5;
    quoteTopics = parsed.$6;
    ready = true;
    notifyListeners();
  }
}

typedef _Parsed = (List<IssueInfo>, List<ArticleIndex>, Map<String, (String, int?, int)>, List<Quote>, List<String>, List<String>);

_Parsed _parse(List<String> raw) {
  final man = jsonDecode(raw[0]) as Map<String, dynamic>;
  final issues = (man['issues'] as List).map((j) => IssueInfo.fromJson(j as Map<String, dynamic>)).toList();
  final arts = jsonDecode(raw[1]) as Map<String, dynamic>;
  final index = (arts['a'] as List).map((a) => ArticleIndex.fromJson(a as List)).toList();
  final byIssue = <String, (String, int?, int)>{};
  (arts['issues'] as Map<String, dynamic>).forEach((k, v) {
    final l = v as List;
    byIssue[k] = (l[0] as String, (l[1] as num?)?.toInt(), (l[2] as num?)?.toInt() ?? 0);
  });
  final q = jsonDecode(raw[2]) as Map<String, dynamic>;
  final quotes = (q['quotes'] as List).map((j) => Quote.fromJson(j as Map<String, dynamic>)).toList();
  return (issues, index, byIssue, quotes, ((q['photos'] ?? const []) as List).cast<String>(), ((q['topics'] ?? const []) as List).cast<String>());
}

List<QuranVerse> _parseQuran(String raw) => ((jsonDecode(raw) as Map<String, dynamic>)['v'] as List).map((v) => QuranVerse.fromJson(v as List)).toList();
