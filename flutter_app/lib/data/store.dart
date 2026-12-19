import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// What the app remembers on this phone. The keys are the same as the current app's
/// (soiProgress, soiRead, soiSavedArticles, …) so the two stay easy to compare.
class Store extends ChangeNotifier {
  Store(this._p);

  final SharedPreferences _p;

  static Future<Store> open() async => Store(await SharedPreferences.getInstance());

  dynamic _get(String k, dynamic fallback) {
    final s = _p.getString(k);
    if (s == null) return fallback;
    try {
      return jsonDecode(s);
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _set(String k, Object? v, {bool notify = true}) async {
    await _p.setString(k, jsonEncode(v));
    if (notify) notifyListeners();
  }

  static String dayKey([DateTime? d]) => (d ?? DateTime.now()).toUtc().toIso8601String().substring(0, 10);

  // ---- progress ("Continue where you left") ----
  Progress? get progress {
    final j = _get('soiProgress', null);
    return j is Map<String, dynamic> ? Progress.fromJson(j) : null;
  }

  Future<void> setProgress(Progress? p) => _set('soiProgress', p?.toJson());

  // ---- articles read: {slug: {id: timestamp}} ----
  Map<String, Map<String, int>> get read {
    final j = _get('soiRead', <String, dynamic>{});
    final out = <String, Map<String, int>>{};
    if (j is Map) {
      j.forEach((s, v) {
        if (v is Map) out[s as String] = v.map((k, t) => MapEntry(k as String, (t as num).toInt()));
      });
    }
    return out;
  }

  int readCount(String slug) => read[slug]?.length ?? 0;
  bool isRead(String slug, String id) => read[slug]?.containsKey(id) ?? false;

  Future<void> markRead(String slug, String id) async {
    final r = read;
    final m = r.putIfAbsent(slug, () => {});
    if (m.containsKey(id)) return;
    m[id] = DateTime.now().millisecondsSinceEpoch;
    await _set('soiRead', r, notify: false);
    await markDay();
    notifyListeners();
  }

  bool get readToday {
    final k = dayKey();
    return read.values.any((m) => m.values.any((t) => dayKey(DateTime.fromMillisecondsSinceEpoch(t)) == k));
  }

  Future<void> markDay() async {
    final d = Map<String, dynamic>.from(_get('soiDays', <String, dynamic>{}) as Map);
    final k = dayKey();
    if (d[k] == null) {
      d[k] = 1;
      await _set('soiDays', d, notify: false);
    }
  }

  // ---- saved quotes ----
  List<Map<String, dynamic>> get savedQuotes => ((_get('soiSavedQuotes', const []) as List).cast<Map<String, dynamic>>());
  bool hasQuote(Quote q) => savedQuotes.any((x) => x['t'] == q.text);

  /// returns true when the quote is now saved
  Future<bool> toggleQuote(Quote q) async {
    final l = savedQuotes;
    final n = l.where((x) => x['t'] != q.text).toList();
    if (n.length == l.length) n.insert(0, {'t': q.text, 's': q.slug, 'a': q.articleId, 'at': q.articleTitle, 'n': q.number, 'p': q.period});
    await _set('soiSavedQuotes', n);
    return n.length > l.length;
  }

  /// the Quotes page's "Swipe the card" hint goes once a card has been swiped
  bool get quotesSwiped => (_get('soiQ3Swiped', 0) as num) != 0;
  Future<void> setQuotesSwiped() => _set('soiQ3Swiped', 1);

  // ---- saved articles ----
  List<Map<String, dynamic>> get savedArticles => ((_get('soiSavedArticles', const []) as List).cast<Map<String, dynamic>>());
  bool hasArticle(String slug, String id) => savedArticles.any((a) => a['slug'] == slug && a['id'] == id);

  // ---- listening (the same keys as the current app) ----
  /// how far each article was read or listened to: {slug: {id: 0..1}}
  Map<String, double> artFrac(String slug) {
    final j = _get('soiArtFrac', <String, dynamic>{});
    final m = j is Map ? j[slug] : null;
    if (m is! Map) return const {};
    return m.map((k, v) => MapEntry(k as String, (v as num).toDouble()));
  }

  /// keeps the furthest point reached; [notify] when a card's bar should move
  Future<void> setFrac(String slug, String id, double f, {bool notify = false}) async {
    final j = _get('soiArtFrac', <String, dynamic>{});
    final all = j is Map ? Map<String, dynamic>.from(j) : <String, dynamic>{};
    final m = Map<String, dynamic>.from((all[slug] as Map?) ?? const {});
    if (((m[id] as num?) ?? 0) >= f) return;
    m[id] = (f * 100).round() / 100;
    all[slug] = m;
    await _set('soiArtFrac', all, notify: notify);
  }

  double get rate => (_get('soiRate', 1) as num).toDouble();
  set rate(double v) => _set('soiRate', v, notify: false);

  bool get autoplay => (_get('soiAutoplay', 1) as num) != 0;
  set autoplay(bool v) => _set('soiAutoplay', v ? 1 : 0, notify: false);

  /// 0 after "Sleep: end of this article" (the next article does not start)
  bool get autoNext => (_get('soiAutoNext', 1) as num) != 0;
  set autoNext(bool v) => _set('soiAutoNext', v ? 1 : 0, notify: false);

  /// read along: the page follows the voice and the sentence being read is marked
  /// article text size on top of the phone's own: 0.9, 1, 1.15 or 1.3
  double get readerSize => (_get('soiReaderSize', 1) as num).toDouble();
  Future<void> setReaderSize(double v) => _set('soiReaderSize', v);

  bool get readAlong => _p.getString('soiAudioFollow') != '0';
  set readAlong(bool v) {
    _p.setString('soiAudioFollow', v ? '1' : '0');
    notifyListeners();
  }

  /// the full player's words card
  bool get playerWords => (_get('soiReadAlong', 0) as num) != 0;
  set playerWords(bool v) => _set('soiReadAlong', v ? 1 : 0);

  /// what is playing or was playing last: {slug, id, title, label, src, t, dur, playing, at}
  Map<String, dynamic>? get now {
    final j = _get('soiNow', null);
    return j is Map<String, dynamic> && (j['slug'] ?? '') != '' ? j : null;
  }

  Future<void> setNow(Map<String, dynamic>? n) => _set('soiNow', n, notify: false);

  // ---- small daily marks and counters ----
  String get quoteDay => _p.getString('soiQuoteDay') ?? '';
  Future<void> setQuoteDay() async {
    await _p.setString('soiQuoteDay', dayKey());
    notifyListeners();
  }

  String get quizDay => _p.getString('soiQuizDay') ?? '';

  /// soiQuizBest: the best score per issue; soiGems: gems earned in quizzes on this phone
  int? quizBest(String slug) => ((_get('soiQuizBest', const {}) as Map)[slug] as num?)?.toInt();
  int get gems => (_get('soiGems', 0) as num).toInt();

  Future<void> finishQuiz(String slug, int score, int gems) async {
    final b = Map<String, dynamic>.from(_get('soiQuizBest', const {}) as Map);
    b[slug] = score > ((b[slug] as num?) ?? 0) ? score : (b[slug] ?? score);
    await _p.setString('soiQuizBest', jsonEncode(b));
    await _p.setString('soiGems', jsonEncode(this.gems + gems));
    await _p.setString('soiQuizDay', dayKey());
    notifyListeners();
  }

  /// soiGreetN: which greeting line to show, moves on each time Home opens
  int takeGreetN() {
    final k = _p.getInt('soiGreetN') ?? 0;
    _p.setInt('soiGreetN', k + 1);
    return k;
  }

  /// the signed-in reader (null when signed out); the old flag still turns on the sample profile in screenshots
  Account? get account {
    final j = _get('soiAccount', null);
    return j is Map<String, dynamic> ? Account.fromJson(j) : null;
  }

  bool get signedIn => account != null || (_p.getBool('soi-signed-in') ?? false);

  Future<void> setAccount(Account? a) async {
    if (a == null) {
      if (_p.getString('soiAccount') == null) return;
      await _p.remove('soiAccount');
      notifyListeners();
      return;
    }
    await _set('soiAccount', a.toJson());
  }

  bool get welcomed => _p.getBool('soiWelcomed') ?? false;
  Future<void> setWelcomed() async {
    await _p.setBool('soiWelcomed', true);
    notifyListeners();
  }

  Set<String> get videosWatched => ((_get('soiVideosSeen', const []) as List).cast<String>()).toSet();
  Future<void> markVideo(String name) => _set('soiVideosSeen', (videosWatched..add(name)).toList());

  /// issues saved for offline reading (Phase 5 adds the audio downloads)
  Set<String> get offlineIssues => ((_get('soiOffline', const []) as List).cast<String>()).toSet();
  Future<void> setOffline(String slug, bool on) async {
    final s = offlineIssues;
    on ? s.add(slug) : s.remove(slug);
    await _set('soiOffline', s.toList());
  }
}

class Account {
  const Account({required this.name, required this.email, this.photo, this.since});
  final String name, email;
  final String? photo;
  final DateTime? since;

  Map<String, dynamic> toJson() => {'name': name, 'email': email, 'photo': photo, 'since': since?.toIso8601String()};

  @override
  bool operator ==(Object other) => other is Account && other.name == name && other.email == email && other.photo == photo && other.since == since;
  @override
  int get hashCode => Object.hash(name, email, photo, since);
  factory Account.fromJson(Map<String, dynamic> j) => Account(
    name: j['name'] as String? ?? '',
    email: j['email'] as String? ?? '',
    photo: j['photo'] as String?,
    since: DateTime.tryParse(j['since'] as String? ?? ''),
  );
}
