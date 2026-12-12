/// Recordings saved on the phone for listening without internet.
///
/// The text of every issue already ships inside the app; a recording is fetched only when someone asks
/// for it (the Download button on an article, or "Download all" on an issue's Audio tab). Files live in the
/// app's own storage, so they need no permission and go away when the app is removed.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// One saved recording, with what the Downloads list shows.
class SavedAudio {
  const SavedAudio({required this.url, required this.slug, required this.id, required this.title, required this.period, required this.bytes, required this.at});

  final String url, slug, id, title, period;
  final int bytes;
  final int at; // ms since epoch

  Map<String, Object> toJson() => {'url': url, 'slug': slug, 'id': id, 'title': title, 'period': period, 'bytes': bytes, 'at': at};

  static SavedAudio? fromJson(Object? j) {
    if (j is! Map) return null;
    final url = j['url'], slug = j['slug'], id = j['id'];
    if (url is! String || slug is! String || id is! String) return null;
    return SavedAudio(
      url: url,
      slug: slug,
      id: id,
      title: '${j['title'] ?? ''}',
      period: '${j['period'] ?? ''}',
      bytes: (j['bytes'] as num?)?.toInt() ?? 0,
      at: (j['at'] as num?)?.toInt() ?? 0,
    );
  }
}

class Downloads extends ChangeNotifier {
  Downloads([this._client]);

  static final Downloads instance = Downloads();

  http.Client? _client;
  Directory? _dir;
  final Map<String, SavedAudio> _done = {};

  /// recordings being fetched: url → fraction done (0–1, or -1 while the size is unknown)
  final Map<String, double> _busy = {};
  final Map<String, bool> _cancel = {};
  Future<void>? _ready;

  /// Reads the list of saved recordings. Safe to call more than once; does nothing in tests.
  Future<void> init() => _ready ??= _open();

  Future<void> _open() async {
    try {
      final base = await getApplicationSupportDirectory();
      final d = Directory('${base.path}/audio');
      if (!d.existsSync()) d.createSync(recursive: true);
      _dir = d;
      final f = File('${d.path}/index.json');
      if (f.existsSync()) {
        final l = jsonDecode(f.readAsStringSync());
        if (l is List) {
          for (final j in l) {
            final s = SavedAudio.fromJson(j);
            if (s != null && File(_path(s.url)).existsSync()) _done[s.url] = s;
          }
        }
      }
      // half-finished files from a download the app was closed during
      for (final e in d.listSync()) {
        if (e.path.endsWith('.part')) e.deleteSync();
      }
      notifyListeners();
    } catch (_) {
      // no storage (tests, or a phone that refuses): downloads simply stay off
    }
  }

  String _path(String url) {
    final name = Uri.parse(url).pathSegments.isEmpty ? url.hashCode.toString() : Uri.parse(url).pathSegments.last;
    return '${_dir!.path}/${name.replaceAll(RegExp(r'[^\w.\-]'), '_')}';
  }

  bool get available => _dir != null;

  List<SavedAudio> get all => _done.values.toList()..sort((a, b) => b.at.compareTo(a.at));

  int get totalBytes => _done.values.fold(0, (a, s) => a + s.bytes);

  bool isSaved(String url) => _done.containsKey(url);

  /// fraction fetched, or null when this recording is not being fetched
  double? progress(String url) => _busy[url];

  /// the file to play instead of the internet address, when the recording is on the phone
  String? localFile(String url) {
    if (!_done.containsKey(url) || _dir == null) return null;
    final p = _path(url);
    return File(p).existsSync() ? p : null;
  }

  /// for tests: keep files in [d] instead of the app's storage
  @visibleForTesting
  void useDir(Directory d) {
    _dir = d;
    _ready = Future.value();
  }

  /// for tests: start empty
  @visibleForTesting
  void forget() {
    _done.clear();
    _busy.clear();
  }

  /// for screenshots: show recordings as saved without touching storage
  @visibleForTesting
  void pretend(List<SavedAudio> l, {Map<String, double> busy = const {}}) {
    for (final s in l) {
      _done[s.url] = s;
    }
    _busy.addAll(busy);
    notifyListeners();
  }

  /// Fetches one recording. Returns true when it is saved, false when it failed or was cancelled.
  Future<bool> fetch({required String url, required String slug, required String id, required String title, required String period}) async {
    await init();
    if (url.isEmpty || _dir == null) return false;
    if (_done.containsKey(url)) return true;
    if (_busy.containsKey(url)) return false;
    _busy[url] = -1;
    _cancel.remove(url);
    notifyListeners();
    final path = _path(url), part = File('$path.part');
    final client = _client ??= http.Client();
    IOSink? sink;
    try {
      final res = await client.send(http.Request('GET', Uri.parse(url))).timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      final total = res.contentLength ?? 0;
      var got = 0, lastTick = 0;
      sink = part.openWrite();
      await for (final chunk in res.stream.timeout(const Duration(seconds: 30))) {
        if (_cancel[url] == true) throw const _Cancelled();
        sink.add(chunk);
        got += chunk.length;
        final now = DateTime.now().millisecondsSinceEpoch;
        if (total > 0 && now - lastTick > 150) {
          lastTick = now;
          _busy[url] = got / total;
          notifyListeners();
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (got == 0 || (total > 0 && got < total)) throw const HttpException('incomplete');
      part.renameSync(path);
      _done[url] = SavedAudio(url: url, slug: slug, id: id, title: title, period: period, bytes: got, at: DateTime.now().millisecondsSinceEpoch);
      _write();
      return true;
    } catch (_) {
      try {
        await sink?.close();
      } catch (_) {}
      if (part.existsSync()) part.deleteSync();
      return false;
    } finally {
      _busy.remove(url);
      _cancel.remove(url);
      notifyListeners();
    }
  }

  void cancel(String url) => _cancel[url] = true;

  Future<void> remove(String url) async {
    final s = _done.remove(url);
    if (s != null && _dir != null) {
      final f = File(_path(url));
      if (f.existsSync()) f.deleteSync();
      _write();
    }
    notifyListeners();
  }

  Future<void> removeAll() async {
    for (final u in _done.keys.toList()) {
      if (_dir != null) {
        final f = File(_path(u));
        if (f.existsSync()) f.deleteSync();
      }
    }
    _done.clear();
    _write();
    notifyListeners();
  }

  void _write() {
    if (_dir == null) return;
    try {
      File('${_dir!.path}/index.json').writeAsStringSync(jsonEncode([for (final s in _done.values) s.toJson()]));
    } catch (_) {}
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}

/// "2.1 MB", "640 KB"
String sizeLabel(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(bytes >= 100 * 1024 * 1024 ? 0 : 1)} MB';
  return '${(bytes / 1024).ceil()} KB';
}
