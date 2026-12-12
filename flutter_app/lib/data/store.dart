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

  // ---- saved articles ----
  List<Map<String, dynamic>> get savedArticles => ((_get('soiSavedArticles', const []) as List).cast<Map<String, dynamic>>());
  bool hasArticle(String slug, String id) => savedArticles.any((a) => a['slug'] == slug && a['id'] == id);

  // ---- small daily marks and counters ----
  String get quoteDay => _p.getString('soiQuoteDay') ?? '';
  Future<void> setQuoteDay() async {
    await _p.setString('soiQuoteDay', dayKey());
    notifyListeners();
  }

  String get quizDay => _p.getString('soiQuizDay') ?? '';

  /// soiGreetN: which greeting line to show, moves on each time Home opens
  int takeGreetN() {
    final k = _p.getInt('soiGreetN') ?? 0;
    _p.setInt('soiGreetN', k + 1);
    return k;
  }

  bool get signedIn => _p.getBool('soi-signed-in') ?? false;
  bool get welcomed => _p.getBool('soiWelcomed') ?? false;

  Set<String> get videosWatched => ((_get('soiVideosSeen', const []) as List).cast<String>()).toSet();

  /// issues saved for offline reading (Phase 5 adds the audio downloads)
  Set<String> get offlineIssues => ((_get('soiOffline', const []) as List).cast<String>()).toSet();
  Future<void> setOffline(String slug, bool on) async {
    final s = offlineIssues;
    on ? s.add(slug) : s.remove(slug);
    await _set('soiOffline', s.toList());
  }
}
