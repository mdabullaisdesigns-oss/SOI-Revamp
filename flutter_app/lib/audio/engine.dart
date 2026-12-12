import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../data/downloads.dart';
import '../data/issue.dart';
import '../data/models.dart';
import '../data/store.dart';

/// One article's recording, with what the screens need to show it.
class Track {
  const Track({
    required this.slug,
    required this.id,
    required this.title,
    required this.kicker,
    required this.author,
    required this.num,
    required this.issueLabel,
    required this.period,
    required this.number,
    required this.url,
    required this.dur,
    required this.starts,
    required this.articleIndex,
    required this.articleCount,
  });

  final String slug, id, title, kicker, author, num, issueLabel, period, url;
  final int? number;
  final double dur;
  final List<double> starts;
  final int articleIndex, articleCount;

  String get cover => 'assets/covers/$slug.webp';

  /// "Article 1 of 18 · Issue 133"
  String get place => 'Article ${articleIndex + 1} of $articleCount${number != null ? ' · Issue $number' : ''}';

  /// "Issue 133 · November–December 2026"
  String get issueLong => (number != null ? 'Issue $number · ' : '') + period;

  int get minutes => dur > 0 ? (dur / 60).round().clamp(1, 999) : 0;

  factory Track.of(IssueData issue, Article a, {String? issueLabel}) => Track(
    slug: issue.slug,
    id: a.id,
    title: a.title,
    kicker: a.kicker,
    author: a.author,
    num: a.num,
    issueLabel: issueLabel ?? issue.label,
    period: issue.period,
    number: issue.number,
    url: a.audio ?? '',
    dur: a.dur,
    starts: a.starts,
    articleIndex: a.index,
    articleCount: issue.articles.length,
  );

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
}

/// the saved file when the recording is on the phone, otherwise the internet address
Uri audioUri(String url) {
  final f = Downloads.instance.localFile(url);
  return f != null ? Uri.file(f) : Uri.parse(url);
}

enum Sleep { off, m10, m20, m30, endOfArticle }

/// The one audio player of the whole app. Every screen talks to this same object, so the sound never stops
/// or restarts when you move between screens, and the listening bar always knows exactly what is playing.
/// The lock screen and notification controls (audio_service) drive the same player.
class AudioEngine extends ChangeNotifier {
  AudioEngine(this.store, this.issues) {
    instance = this;
  }

  final Store store;
  final IssueStore issues;

  /// set in main(); screens reach the engine through Provider
  static AudioEngine? instance;

  Track? track;
  List<Track> queue = const []; // the issue's articles that have a recording
  bool playing = false;
  bool loading = false;
  String? error;
  late double rate = store.rate;
  late bool autoplay = store.autoplay;
  Sleep sleep = Sleep.off;
  DateTime? sleepAt;

  /// seconds left before the next article starts (null when no countdown)
  int? countdown;

  final position = ValueNotifier<Duration>(Duration.zero);

  /// the sentence the voice is reading (index into the article's sentences, -1 when none)
  final sentence = ValueNotifier<int>(-1);

  Duration get duration {
    final d = _player?.duration;
    if (d != null && d > Duration.zero) return d;
    return Duration(milliseconds: ((track?.dur ?? 0) * 1000).round());
  }

  double get fraction {
    final d = duration.inMilliseconds;
    return d <= 0 ? 0 : (position.value.inMilliseconds / d).clamp(0.0, 1.0);
  }

  /// minutes left to listen ("3 min left")
  int get minutesLeft {
    final d = duration.inSeconds - position.value.inSeconds;
    return d <= 0 ? 0 : (d / 60).ceil().clamp(1, 999);
  }

  int get queueIndex => track == null ? -1 : queue.indexWhere((t) => t.id == track!.id);
  Track? get nextTrack {
    final i = queueIndex;
    return i >= 0 && i + 1 < queue.length ? queue[i + 1] : null;
  }

  Track? get prevTrack {
    final i = queueIndex;
    return i > 0 ? queue[i - 1] : null;
  }

  bool isPlaying(String slug, String id) => playing && track?.slug == slug && track?.id == id;
  bool isCurrent(String slug, String id) => track?.slug == slug && track?.id == id;

  AudioPlayer? _player;
  _Handler? _handler;
  String? _loadedUrl;
  Timer? _cdTimer, _sleepTimer;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);
  final _subs = <StreamSubscription<dynamic>>[];

  // ------------------------------------------------------------------ start up
  /// Sets up the player, the phone's audio session and the lock-screen controls, then brings back what was
  /// playing last time (paused, at the same second).
  Future<void> init() async {
    final p = AudioPlayer();
    _player = p;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
    } catch (_) {}
    try {
      _handler = await AudioService.init(
        builder: () => _Handler(this),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'in.co.spiritofislam.app.listening',
          androidNotificationChannelName: 'Listening',
          androidNotificationChannelDescription: 'The article you are listening to',
          androidNotificationIcon: 'drawable/ic_stat_listen',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
          fastForwardInterval: Duration(seconds: 10),
          rewindInterval: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      debugPrint('audio_service: $e'); // the app still plays, only without lock-screen controls
    }
    _subs.add(p.playerStateStream.listen(_onState));
    _subs.add(p.positionStream.listen(_onPosition));
    _subs.add(p.playbackEventStream.listen((_) => _publish(), onError: (Object e, StackTrace _) => _fail(e)));
    await _restore();
  }

  Future<void> _restore() async {
    final n = store.now;
    if (n == null) return;
    try {
      final issue = await issues.load(n['slug'] as String);
      final a = issue.article((n['id'] ?? '') as String);
      if (a == null || !a.hasAudio) return;
      _setQueue(issue, a);
      final t = (n['t'] as num?)?.toDouble() ?? 0;
      _setPos(Duration(milliseconds: (t * 1000).round()));
      playing = false;
      notifyListeners();
      _publish();
    } catch (_) {}
  }

  void _setQueue(IssueData issue, Article a) {
    queue = [for (final x in issue.withAudio) Track.of(issue, x)];
    track = queue.firstWhere((t) => t.id == a.id, orElse: () => Track.of(issue, a));
  }

  // ------------------------------------------------------------------ controls
  /// Plays [a] from [issue]. If it is already the article playing, it keeps going (or resumes) from where it is,
  /// unless [at] asks for a particular second.
  Future<void> playArticle(IssueData issue, Article a, {double? at, bool start = true}) async {
    if (!a.hasAudio) return;
    _cancelCountdown();
    final same = isCurrent(issue.slug, a.id);
    if (same && at == null) {
      if (start && !playing) await play();
      return;
    }
    _setQueue(issue, a);
    error = null;
    double from = at ?? 0;
    if (at == null) {
      // carry on where this article was left, unless it was finished
      final f = store.artFrac(issue.slug)[a.id] ?? 0;
      if (f > .02 && f < .97 && a.dur > 0) from = f * a.dur;
    }
    _setPos(Duration(milliseconds: (from * 1000).round()));
    notifyListeners();
    await _load(from);
    if (start) await play();
  }

  Future<void> playTrack(Track t, {double? at}) async {
    final issue = await issues.load(t.slug);
    final a = issue.article(t.id);
    if (a != null) await playArticle(issue, a, at: at);
  }

  Future<void> _load(double fromSeconds) async {
    final t = track, p = _player;
    if (t == null || p == null) return;
    loading = true;
    notifyListeners();
    try {
      _loadedUrl = t.url;
      await p.setAudioSource(AudioSource.uri(audioUri(t.url)), initialPosition: Duration(milliseconds: (fromSeconds * 1000).round()));
      await p.setSpeed(rate);
      _publishItem();
    } catch (e) {
      _loadedUrl = null;
      _fail(e);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> play() async {
    final p = _player;
    if (track == null) return;
    if (clip.value != null) await stopClip();
    if (p == null) {
      playing = true; // screenshots and tests: no real player
      notifyListeners();
      return;
    }
    error = null;
    if (_loadedUrl != track!.url) await _load(position.value.inMilliseconds / 1000);
    if (error != null) return;
    if (p.processingState == ProcessingState.completed) await p.seek(Duration.zero);
    unawaited(p.play());
  }

  Future<void> pause() async {
    final p = _player;
    if (p == null) {
      playing = false;
      notifyListeners();
      return;
    }
    await p.pause();
    _save(force: true);
  }

  Future<void> toggle() => playing ? pause() : play();

  // ------------------------------------------------------------------ quote clips
  /// the quote clip playing (its key), or null. A clip is a few seconds of a recording; the article,
  /// if one was playing, pauses for it and stays where it was.
  final clip = ValueNotifier<String?>(null);
  AudioPlayer? _clipPlayer;
  final _clipSubs = <StreamSubscription<dynamic>>[];

  /// Plays (or, if it is the one playing, stops) a quote clip from [from] to [to] seconds of [url].
  /// Throws when the clip cannot be loaded (no internet).
  // A quote's clip is a few seconds cut from a whole article recording, so starting it means fetching the
  // file and jumping into it. The quotes page readies the clip of the quote on screen ahead of time
  // (prepareClip), so pressing Listen only has to seek within a file that is already open.
  String? _readyUrl;
  Future<void>? _readying;

  /// Opens [url] in the clip player at [from] without playing it. Does nothing while a clip plays.
  Future<void> prepareClip(String url, {double from = 0}) async {
    if (_player == null || clip.value != null || url.isEmpty) return;
    final p = _clipPlayer ??= AudioPlayer();
    final at = Duration(milliseconds: (from * 1000).round());
    if (_readyUrl == url) return;
    _readyUrl = url;
    final f = _readying = p.setAudioSource(AudioSource.uri(audioUri(url)), initialPosition: at).then((_) {});
    try {
      await f;
    } catch (_) {
      if (_readyUrl == url) _readyUrl = null; // no internet or interrupted: playClip loads it again
    }
  }

  Future<void> playClip(String key, String url, {double from = 0, double to = 0}) async {
    if (clip.value == key) return stopClip();
    await stopClip();
    if (playing) await pause();
    clip.value = key;
    if (_player == null) return; // screenshots and tests: no real player
    final p = _clipPlayer ??= AudioPlayer();
    final at = Duration(milliseconds: (from * 1000).round());
    try {
      var ready = false;
      if (_readyUrl == url && _readying != null) {
        try {
          await _readying;
          ready = _readyUrl == url;
        } catch (_) {}
      }
      if (ready) {
        await p.seek(at);
      } else {
        _readyUrl = url;
        await (_readying = p.setAudioSource(AudioSource.uri(audioUri(url)), initialPosition: at).then((_) {}));
      }
      if (clip.value != key) return;
      _clipSubs.add(
        p.positionStream.listen((d) {
          if (to > 0 && d.inMilliseconds / 1000 >= to) stopClip();
        }),
      );
      _clipSubs.add(
        p.playerStateStream.listen((st) {
          if (st.processingState == ProcessingState.completed) stopClip();
        }),
      );
      unawaited(p.play());
    } catch (e) {
      _readyUrl = null;
      await stopClip();
      rethrow;
    }
  }

  Future<void> stopClip() async {
    for (final s in _clipSubs) {
      unawaited(s.cancel());
    }
    _clipSubs.clear();
    clip.value = null;
    await _clipPlayer?.pause(); // pause, not stop: the file stays open, so the same quote starts again at once
  }

  Future<void> seek(Duration d) async {
    if (track == null) return;
    final max = duration;
    var to = d < Duration.zero ? Duration.zero : d;
    if (max > Duration.zero && to > max) to = max;
    _setPos(to);
    if (_player != null && _loadedUrl == track!.url) await _player!.seek(to);
    _save(force: true);
  }

  Future<void> seekSeconds(double s) => seek(Duration(milliseconds: (s * 1000).round()));
  Future<void> skip(int seconds) => seek(position.value + Duration(seconds: seconds));

  /// tap on a sentence: the voice jumps there and plays
  Future<void> seekSentence(IssueData issue, Article a, int s) async {
    if (s < 0 || s >= a.starts.length) return;
    if (!isCurrent(issue.slug, a.id)) {
      await playArticle(issue, a, at: a.starts[s]);
      return;
    }
    await seekSeconds(a.starts[s]);
    if (!playing) await play();
  }

  Future<void> next() async {
    final n = nextTrack;
    if (n != null) await playTrack(n, at: 0);
  }

  /// back to the start of this article, or to the previous one when already near the start
  Future<void> previous() async {
    final p = prevTrack;
    if (position.value.inSeconds > 4 || p == null) {
      await seek(Duration.zero);
    } else {
      await playTrack(p, at: 0);
    }
  }

  Future<void> setRate(double r) async {
    rate = r;
    store.rate = r;
    await _player?.setSpeed(r);
    notifyListeners();
    _publish();
  }

  void setAutoplay(bool on) {
    autoplay = on;
    store.autoplay = on;
    if (!on) _cancelCountdown();
    notifyListeners();
  }

  void setSleep(Sleep s) {
    _sleepTimer?.cancel();
    sleep = s;
    sleepAt = null;
    store.autoNext = s != Sleep.endOfArticle;
    final m = switch (s) {
      Sleep.m10 => 10,
      Sleep.m20 => 20,
      Sleep.m30 => 30,
      _ => 0,
    };
    if (m > 0) {
      sleepAt = DateTime.now().add(Duration(minutes: m));
      _sleepTimer = Timer(Duration(minutes: m), () {
        pause();
        sleep = Sleep.off;
        sleepAt = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  /// the × on the listening bar: stop and forget what was playing
  Future<void> close() async {
    _cancelCountdown();
    _sleepTimer?.cancel();
    sleep = Sleep.off;
    _save(force: true);
    await _player?.stop();
    _loadedUrl = null;
    track = null;
    queue = const [];
    playing = false;
    error = null;
    _setPos(Duration.zero);
    await store.setNow(null);
    notifyListeners();
    await _handler?.clear();
  }

  // ------------------------------------------------------------------ autoplay countdown
  void _startCountdown() {
    if (nextTrack == null) return;
    countdown = 3;
    notifyListeners();
    _cdTimer?.cancel();
    _cdTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      final c = (countdown ?? 1) - 1;
      if (c <= 0) {
        t.cancel();
        countdown = null;
        next();
      } else {
        countdown = c;
      }
      notifyListeners();
    });
  }

  void playNow() {
    _cancelCountdown();
    next();
  }

  void cancelCountdown() {
    _cancelCountdown();
    notifyListeners();
  }

  void _cancelCountdown() {
    _cdTimer?.cancel();
    _cdTimer = null;
    countdown = null;
  }

  // ------------------------------------------------------------------ player events
  void _onState(PlayerState s) {
    final was = playing;
    playing = s.playing && s.processingState != ProcessingState.completed;
    loading = s.playing && (s.processingState == ProcessingState.loading || s.processingState == ProcessingState.buffering);
    if (s.processingState == ProcessingState.completed) _ended();
    if (was != playing) _save(force: true);
    notifyListeners();
  }

  void _ended() {
    final t = track;
    if (t == null) return;
    _player?.pause();
    playing = false;
    store.setFrac(t.slug, t.id, 1, notify: true);
    store.markRead(t.slug, t.id);
    _save(force: true, done: true);
    if (sleep == Sleep.endOfArticle) {
      sleep = Sleep.off;
      store.autoNext = true;
      return;
    }
    if (autoplay && store.autoNext) _startCountdown();
  }

  void _onPosition(Duration d) {
    if (track == null || _loadedUrl != track!.url) return;
    _setPos(d);
    _save();
  }

  void _setPos(Duration d) {
    position.value = d;
    final t = track;
    sentence.value = t == null ? -1 : t.sentenceAt(d.inMilliseconds / 1000);
  }

  void _fail(Object e) {
    debugPrint('audio: $e');
    error = 'This recording could not be played. Check the internet connection and try again.';
    playing = false;
    loading = false;
    notifyListeners();
  }

  // ------------------------------------------------------------------ remembering
  /// every 3 seconds (and on pause/stop): what is playing, how far, and "Continue where you left"
  void _save({bool force = false, bool done = false}) {
    final t = track;
    if (t == null) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastSave).inMilliseconds < 3000) return;
    _lastSave = now;
    final sec = position.value.inMilliseconds / 1000;
    final dur = duration.inMilliseconds / 1000;
    final frac = done ? 1.0 : (dur > 0 ? (sec / dur).clamp(0.0, 1.0) : 0.0);
    store.setNow({
      'slug': t.slug,
      'id': t.id,
      'title': t.title,
      'label': t.issueLabel,
      'src': t.url,
      't': sec,
      'dur': dur,
      'playing': playing,
      'at': now.millisecondsSinceEpoch,
    });
    if (frac > 0) store.setFrac(t.slug, t.id, frac, notify: force);
    store.setProgress(Progress(slug: t.slug, id: t.id, title: t.title, label: t.issueLabel, t: done ? 0 : sec, dur: dur, frac: frac, min: t.minutes));
  }

  // ------------------------------------------------------------------ lock screen / notification
  void _publish() {
    final h = _handler, p = _player;
    if (h == null || p == null) return;
    final hasNext = nextTrack != null, hasPrev = true;
    h.playbackState.add(
      PlaybackState(
        controls: [
          if (hasPrev) MediaControl.skipToPrevious,
          MediaControl.rewind,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.fastForward,
          if (hasNext) MediaControl.skipToNext,
        ],
        systemActions: const {MediaAction.seek, MediaAction.seekForward, MediaAction.seekBackward},
        androidCompactActionIndices: const [1, 2, 3],
        processingState: switch (p.processingState) {
          ProcessingState.idle => track == null ? AudioProcessingState.idle : AudioProcessingState.ready,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: p.position,
        bufferedPosition: p.bufferedPosition,
        speed: rate,
      ),
    );
  }

  Future<void> _publishItem() async {
    final h = _handler, t = track;
    if (h == null || t == null) return;
    h.mediaItem.add(
      MediaItem(
        id: t.url,
        title: t.title,
        artist: t.author.isEmpty ? 'Spirit of Islam' : t.author,
        album: t.issueLong,
        duration: duration > Duration.zero ? duration : null,
        artUri: await _art(t.slug),
      ),
    );
  }

  /// the issue cover as a file, for the lock screen picture
  static final Map<String, Uri?> _arts = {};
  Future<Uri?> _art(String slug) async {
    if (_arts.containsKey(slug)) return _arts[slug];
    try {
      final data = await rootBundle.load('assets/covers/$slug.webp');
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/soi-cover-$slug.webp');
      if (!await f.exists()) await f.writeAsBytes(data.buffer.asUint8List(), flush: true);
      return _arts[slug] = f.uri;
    } catch (_) {
      return _arts[slug] = null;
    }
  }

  // ------------------------------------------------------------------ screenshots
  /// shows a track without a real player (screenshots and tests)
  void preview(IssueData issue, Article a, {double at = 0, bool isPlaying = true, int? countdownIn}) {
    _setQueue(issue, a);
    _setPos(Duration(milliseconds: (at * 1000).round()));
    playing = isPlaying;
    countdown = countdownIn;
    notifyListeners();
  }

  @override
  void dispose() {
    _clipPlayer?.dispose();
    for (final s in _subs) {
      s.cancel();
    }
    _cdTimer?.cancel();
    _sleepTimer?.cancel();
    _player?.dispose();
    super.dispose();
  }
}

/// What the lock screen, the notification, headphones and the car talk to. It only passes the press on.
class _Handler extends BaseAudioHandler with SeekHandler {
  _Handler(this.e);
  final AudioEngine e;

  @override
  Future<void> play() => e.play();
  @override
  Future<void> pause() => e.pause();
  @override
  Future<void> seek(Duration position) => e.seek(position);
  @override
  Future<void> fastForward() => e.skip(10);
  @override
  Future<void> rewind() => e.skip(-10);
  @override
  Future<void> skipToNext() => e.next();
  @override
  Future<void> skipToPrevious() => e.previous();
  @override
  Future<void> setSpeed(double speed) => e.setRate(speed);
  @override
  Future<void> stop() => e.pause();

  Future<void> clear() async {
    mediaItem.add(null);
    playbackState.add(PlaybackState(processingState: AudioProcessingState.idle, playing: false));
  }
}
