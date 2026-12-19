/// One issue in full: every article's text, its recording and its quiz, read from
/// `assets/content/issue/<slug>.json` (written by site/app_data.py from the website build).
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../app/config.dart';

/// A piece of text with one look: [text], the sentence it belongs to ([s], -1 when it is not read aloud),
/// bold/italic/reference/link and the link's address.
class Run {
  const Run(this.text, this.s, this.bold, this.italic, this.ref, this.link, this.href);
  final String text;
  final int s;
  final bool bold, italic, ref, link;
  final String href;

  factory Run.fromJson(List<dynamic> a) {
    final st = a.length > 2 ? (a[2] ?? '') as String : '';
    return Run(
      a[0] as String,
      a.length > 1 ? (a[1] as num?)?.toInt() ?? -1 : -1,
      st.contains('b'),
      st.contains('i'),
      st.contains('r'),
      st.contains('a'),
      a.length > 3 ? (a[3] ?? '') as String : '',
    );
  }
}

/// A line of text ([runs]) or a box that holds other blocks ([kids]).
class Block {
  const Block(this.kind, {this.runs = const [], this.kids = const [], this.label = '', this.ordered = false, this.img = '', this.alt = '', this.by = ''});
  final String kind, label, img, alt, by;
  final List<Run> runs;
  final List<Block> kids;
  final bool ordered;

  bool get isBox => kids.isNotEmpty;

  /// first and last sentence index inside this block (-1 when none)
  (int, int) get sentences {
    var lo = -1, hi = -1;
    void walk(Block b) {
      for (final r in b.runs) {
        if (r.s < 0) continue;
        if (lo < 0 || r.s < lo) lo = r.s;
        if (r.s > hi) hi = r.s;
      }
      for (final k in b.kids) {
        walk(k);
      }
    }

    walk(this);
    return (lo, hi);
  }

  factory Block.fromJson(Map<String, dynamic> j) => Block(
    (j['k'] ?? 'p') as String,
    runs: ((j['r'] ?? const []) as List).map((r) => Run.fromJson(r as List)).toList(),
    kids: ((j['b'] ?? const []) as List).map((b) => Block.fromJson(b as Map<String, dynamic>)).toList(),
    label: (j['l'] ?? '') as String,
    ordered: j['o'] == true,
    img: (j['img'] ?? '') as String,
    alt: (j['alt'] ?? '') as String,
    by: (j['by'] ?? '') as String,
  );
}

class Article {
  const Article({
    required this.id,
    required this.num,
    required this.kicker,
    required this.title,
    required this.author,
    required this.readMin,
    required this.audio,
    required this.dur,
    required this.starts,
    required this.blocks,
    required this.index,
  });

  final String id, num, kicker, title, author, readMin;
  final String? audio;
  final double dur;
  final List<double> starts; // when each sentence starts, in seconds
  final List<Block> blocks;
  final int index; // place in the issue, from 0

  bool get hasAudio => audio != null && audio!.isNotEmpty;

  /// minutes to listen (rounded up, at least 1), as the current app's mins()
  int get listenMin => dur > 0 ? (dur / 60).round().clamp(1, 999) : 0;

  /// the sentence being read at [t] seconds (-1 before the first)
  int sentenceAt(double t) {
    if (starts.isEmpty || t < starts.first - .05) return -1;
    var lo = 0, hi = starts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (starts[mid] <= t + .05) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  /// the plain text of each sentence, for the full player's read-along
  List<String> get sentenceTexts {
    final out = List<StringBuffer>.generate(starts.length, (_) => StringBuffer());
    void walk(Block b) {
      for (final r in b.runs) {
        if (r.s >= 0 && r.s < out.length) out[r.s].write(r.text == '\n' ? ' ' : r.text);
      }
      for (final k in b.kids) {
        walk(k);
      }
    }

    for (final b in blocks) {
      walk(b);
    }
    return out.map((b) => b.toString().replaceAll(RegExp(r'\s+'), ' ').trim()).toList();
  }

  factory Article.fromJson(Map<String, dynamic> j, int index) {
    final meta = ((j['meta'] ?? const []) as List).cast<String>();
    return Article(
      id: j['id'] as String,
      num: (j['num'] ?? '${index + 1}'.padLeft(2, '0')) as String,
      kicker: (j['kicker'] ?? '') as String,
      title: (j['title'] ?? '') as String,
      author: meta.isNotEmpty ? meta.first : '',
      readMin: meta.length > 1 ? meta[1] : '',
      audio: _abs(j['audio'] as String?),
      dur: _toDouble(j['dur']),
      starts: ((j['s'] ?? const []) as List).map(_toDouble).toList(),
      blocks: ((j['b'] ?? const []) as List).map((b) => Block.fromJson(b as Map<String, dynamic>)).toList(),
      index: index,
    );
  }
}

class QuizQuestion {
  const QuizQuestion(this.q, this.options, this.answer, {this.article = '', this.link = '', this.rationale = '', this.page});
  final String q;
  final List<(String, String)> options; // (answer, explanation)
  final int answer; // index of the right option
  final String article, link, rationale; // the article it comes from, its id, and why the answer is right
  final int? page; // its page in the printed magazine
}

class IssueData {
  const IssueData({
    required this.slug,
    required this.number,
    required this.period,
    required this.label,
    required this.pdf,
    required this.articles,
    required this.quiz,
    required this.quizSeconds,
  });

  final String slug, period, label, pdf;
  final int? number;
  final List<Article> articles;
  final List<QuizQuestion> quiz;
  final int quizSeconds;

  List<Article> get withAudio => articles.where((a) => a.hasAudio).toList();

  Article? article(String id) {
    for (final a in articles) {
      if (a.id == id) return a;
    }
    return null;
  }

  factory IssueData.fromJson(Map<String, dynamic> j) {
    final arts = (j['articles'] as List).cast<Map<String, dynamic>>();
    final qz = j['quiz'] as Map<String, dynamic>?;
    return IssueData(
      slug: j['slug'] as String,
      number: (j['number'] as num?)?.toInt(),
      period: (j['period'] ?? '') as String,
      label: (j['label'] ?? '') as String,
      pdf: SoiConfig.abs((j['pdf'] ?? '') as String),
      articles: [for (var i = 0; i < arts.length; i++) Article.fromJson(arts[i], i)],
      quiz: [
        for (final q in ((qz?['questions'] ?? const []) as List).cast<Map<String, dynamic>>())
          QuizQuestion(
            (q['q'] ?? '') as String,
            [for (final o in (q['options'] as List)) ((o as List)[0] as String, o.length > 1 ? (o[1] ?? '') as String : '')],
            (q['answer'] as num?)?.toInt() ?? 0,
            article: (q['article'] ?? '') as String,
            link: (q['link'] ?? '') as String,
            rationale: (q['rationale'] ?? '') as String,
            page: (q['page'] as num?)?.toInt(),
          ),
      ],
      quizSeconds: (qz?['seconds'] as num?)?.toInt() ?? 30,
    );
  }
}

/// Reads issues on demand and keeps the last few in memory.
class IssueStore {
  IssueStore({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
  final AssetBundle _bundle;
  final Map<String, Future<IssueData>> _cache = {};
  final List<String> _order = [];

  /// already read (no waiting), for the first frame of a page
  final Map<String, IssueData> ready = {};

  Future<IssueData> load(String slug) {
    final have = _cache[slug];
    if (have != null) return have;
    final f = _bundle.loadString('assets/content/issue/$slug.json').then((s) => compute(_parse, s)).then((d) {
      ready[slug] = d;
      return d;
    });
    _cache[slug] = f;
    _order.add(slug);
    if (_order.length > 6) {
      final old = _order.removeAt(0);
      _cache.remove(old);
      ready.remove(old);
    }
    f.then(
      (_) {},
      onError: (Object _) {
        _cache.remove(slug); // try again next time
        _order.remove(slug);
      },
    );
    return f;
  }
}

IssueData _parse(String s) => IssueData.fromJson(jsonDecode(s) as Map<String, dynamic>);

/// a JSON number (int or double) as a double; outside the classes, where `num` is a field name
double _toDouble(Object? x) => x is num ? x.toDouble() : 0;

/// a recording's whole address (the data gives most as site paths); null when there is none
String? _abs(String? u) => u == null || u.isEmpty ? null : SoiConfig.abs(u);
