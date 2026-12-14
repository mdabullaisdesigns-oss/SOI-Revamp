import AVFoundation
import MediaPlayer
import Observation
import UIKit

/// One article's recording, with what the screens need to show it.
struct Track: Hashable, Sendable, Identifiable {
    let slug: String
    let id: String
    let title: String
    let kicker: String
    let author: String
    let num: String
    let period: String
    let number: Int?
    let url: URL
    let dur: Double
    let starts: [Double]
    let articleIndex: Int
    let articleCount: Int

    init(_ issue: IssueData, _ a: Article) {
        slug = issue.slug
        id = a.id
        title = a.title
        kicker = a.kicker
        author = a.author
        num = a.num
        period = issue.period
        number = issue.number
        url = a.audio ?? URL(string: SOIConfig.site)!
        dur = a.dur
        starts = a.starts
        articleIndex = a.index
        articleCount = issue.articles.count
    }

    var cover: String { "covers/\(slug).webp" }

    /// "Article 1 of 18 · Issue 133"
    var place: String { "Article \(articleIndex + 1) of \(articleCount)" + (number.map { " · Issue \($0)" } ?? "") }

    /// "Issue 133 · November–December 2026"
    var issueLong: String { (number.map { "Issue \($0) · " } ?? "") + period }

    var minutes: Int { dur > 0 ? max(1, Int((dur / 60).rounded())) : 0 }

    func sentence(at t: Double) -> Int { Article.sentence(in: starts, at: t) }
}

enum Sleep: Hashable, CaseIterable {
    case off, m10, m20, m30, endOfArticle

    var minutes: Int {
        switch self {
        case .m10: 10
        case .m20: 20
        case .m30: 30
        default: 0
        }
    }

    /// "Sleep 20 min", "Sleep: end"
    var short: String {
        switch self {
        case .off: "Sleep"
        case .endOfArticle: "Sleep: end"
        default: "Sleep \(minutes) min"
        }
    }
}

/// "1×", "1.25×"
func rateLabel(_ r: Double) -> String {
    (r == r.rounded() ? String(Int(r)) : String(format: "%g", r)) + "×"
}

/// The one audio player of the whole app. Every screen talks to this same object, so the sound never
/// stops when you move between screens. The lock screen, Control Center, headphones, CarPlay and the
/// Dynamic Island drive the same player through the system's Now Playing controls.
@MainActor @Observable
final class AudioEngine {
    private(set) var track: Track?
    /// the issue's articles that have a recording
    private(set) var queue: [Track] = []
    private(set) var playing = false
    private(set) var loading = false
    private(set) var error: String?
    private(set) var sleep: Sleep = .off
    private(set) var sleepAt: Date?
    /// seconds left before the next article starts (nil when no countdown)
    private(set) var countdown: Int?
    /// seconds into the recording
    private(set) var position: Double = 0
    /// the sentence the voice is reading (-1 when none)
    private(set) var sentence = -1
    /// set when the full player should open
    var playerOpen = false

    @ObservationIgnored let store: Store
    @ObservationIgnored private var player: AVPlayer?
    @ObservationIgnored private var loadedURL: URL?
    @ObservationIgnored private var timeObserver: Any?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var itemObservers: [NSObjectProtocol] = []
    @ObservationIgnored private var statusObs: NSKeyValueObservation?
    @ObservationIgnored private var timeControlObs: NSKeyValueObservation?
    @ObservationIgnored private var countdownTask: Task<Void, Never>?
    @ObservationIgnored private var sleepTask: Task<Void, Never>?
    @ObservationIgnored private var lastSave = Date.distantPast
    @ObservationIgnored private var artwork: [String: MPMediaItemArtwork] = [:]
    /// screenshots and tests: no real player
    @ObservationIgnored private var previewOnly = false

    init(store: Store) {
        self.store = store
        setUpRemote()
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] n in
            let type = (n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init)
            let resume = ((n.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt) ?? 0) & AVAudioSession.InterruptionOptions.shouldResume.rawValue != 0
            MainActor.assumeIsolated {
                guard let self else { return }
                if type == .began { self.save(force: true) } else if type == .ended && resume { self.play() }
            }
        })
        observers.append(nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] n in
            // headphones taken out: pause, as every Apple app does
            let reason = (n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt).flatMap(AVAudioSession.RouteChangeReason.init)
            MainActor.assumeIsolated {
                if reason == .oldDeviceUnavailable { self?.pause() }
            }
        })
    }

    // MARK: what the screens read

    var duration: Double {
        if let d = player?.currentItem?.duration.seconds, d.isFinite, d > 0 { return d }
        return track?.dur ?? 0
    }

    var fraction: Double {
        let d = duration
        return d <= 0 ? 0 : min(1, max(0, position / d))
    }

    /// minutes left to listen
    var minutesLeft: Int {
        let d = duration - position
        return d <= 0 ? 0 : max(1, Int((d / 60).rounded(.up)))
    }

    var queueIndex: Int { track.flatMap { t in queue.firstIndex { $0.id == t.id } } ?? -1 }
    var nextTrack: Track? { let i = queueIndex; return i >= 0 && i + 1 < queue.count ? queue[i + 1] : nil }
    var prevTrack: Track? { let i = queueIndex; return i > 0 ? queue[i - 1] : nil }

    func isCurrent(_ slug: String, _ id: String) -> Bool { track?.slug == slug && track?.id == id }
    func isPlaying(_ slug: String, _ id: String) -> Bool { playing && isCurrent(slug, id) }

    // MARK: start up

    /// brings back what was playing last time, paused at the same second
    func restore() async {
        guard let n = store.now, let issue = await IssueLoader.shared.load(n.slug), let a = issue.article(n.id), a.hasAudio else { return }
        setQueue(issue, a)
        setPosition(n.t)
        publish()
    }

    private func setQueue(_ issue: IssueData, _ a: Article) {
        queue = issue.withAudio.map { Track(issue, $0) }
        track = queue.first { $0.id == a.id } ?? Track(issue, a)
    }

    // MARK: controls

    /// Plays `a`. If it is already the article playing, it keeps going from where it is, unless `at` asks for a second.
    func play(_ issue: IssueData, _ a: Article, at: Double? = nil, start: Bool = true) {
        guard a.hasAudio else { return }
        cancelCountdown()
        if isCurrent(issue.slug, a.id) && at == nil {
            if start && !playing { play() }
            return
        }
        setQueue(issue, a)
        error = nil
        var from = at ?? 0
        if at == nil {
            // carry on where this article was left, unless it was finished
            let f = store.frac(issue.slug, a.id)
            if f > 0.02 && f < 0.97 && a.dur > 0 { from = f * a.dur }
        }
        setPosition(from)
        load(from: from)
        if start { play() }
    }

    func play(_ t: Track, at: Double? = nil) {
        Task {
            guard let issue = await IssueLoader.shared.load(t.slug), let a = issue.article(t.id) else { return }
            play(issue, a, at: at)
        }
    }

    private func load(from: Double) {
        guard let t = track, !previewOnly else { return }
        try? AVAudioSession.sharedInstance().setActive(true)
        let item = AVPlayerItem(url: Downloads.shared.localFile(t.url) ?? t.url)
        item.audioTimePitchAlgorithm = .timeDomain
        let p = player ?? makePlayer()
        p.replaceCurrentItem(with: item)
        loadedURL = t.url
        loading = true
        statusObs = Self.watchFailure(item) { [weak self] in Task { @MainActor in self?.fail() } }
        if from > 0.5 { p.seek(to: CMTime(seconds: from, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero) }
        for o in itemObservers { NotificationCenter.default.removeObserver(o) }
        itemObservers = []
        itemObservers.append(NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.ended() }
        })
        itemObservers.append(NotificationCenter.default.addObserver(forName: AVPlayerItem.failedToPlayToEndTimeNotification, object: item, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.fail() }
        })
        publishItem()
    }

    private func makePlayer() -> AVPlayer {
        let p = AVPlayer()
        p.automaticallyWaitsToMinimizeStalling = true
        timeObserver = p.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 8), queue: .main) { [weak self] time in
            MainActor.assumeIsolated { self?.tick(time.seconds) }
        }
        timeControlObs = Self.watchStatus(p) { [weak self] st in Task { @MainActor in self?.onStatus(st) } }
        player = p
        return p
    }

    func play() {
        guard let t = track else { return }
        if previewOnly { playing = true; return }
        error = nil
        if loadedURL != t.url { load(from: position) }
        if duration > 0 && position >= duration - 0.3 { seek(to: 0) }
        try? AVAudioSession.sharedInstance().setActive(true)
        player?.rate = Float(store.rate)
        playing = true
        publish()
    }

    func pause() {
        if previewOnly { playing = false; return }
        player?.pause()
        playing = false
        save(force: true)
        publish()
    }

    func toggle() { playing ? pause() : play() }

    func seek(to s: Double) {
        guard track != nil else { return }
        let d = duration
        let to = max(0, d > 0 ? min(s, d) : s)
        setPosition(to)
        if loadedURL == track?.url {
            player?.seek(to: CMTime(seconds: to, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
        }
        save(force: true)
        publish()
    }

    func skip(_ seconds: Double) { seek(to: position + seconds) }

    /// a tap on a sentence: the voice jumps there and plays
    func seek(sentence s: Int, in issue: IssueData, _ a: Article) {
        guard s >= 0, s < a.starts.count else { return }
        if !isCurrent(issue.slug, a.id) { play(issue, a, at: a.starts[s]); return }
        seek(to: a.starts[s])
        if !playing { play() }
    }

    func next() {
        if let n = nextTrack { play(n, at: 0) }
    }

    /// back to the start of this article, or to the one before when already near the start
    func previous() {
        if position > 4 || prevTrack == nil { seek(to: 0) } else if let p = prevTrack { play(p, at: 0) }
    }

    func setRate(_ r: Double) {
        store.rate = r
        if playing { player?.rate = Float(r) }
        publish()
    }

    func setAutoplay(_ on: Bool) {
        store.autoplay = on
        if !on { cancelCountdown() }
    }

    func setSleep(_ s: Sleep) {
        sleepTask?.cancel()
        sleep = s
        sleepAt = nil
        store.autoNext = s != .endOfArticle
        let m = s.minutes
        guard m > 0 else { return }
        sleepAt = Date().addingTimeInterval(Double(m) * 60)
        sleepTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(m * 60))
            guard !Task.isCancelled, let self else { return }
            self.pause()
            self.sleep = .off
            self.sleepAt = nil
        }
    }

    /// stop and forget what was playing
    func close() {
        cancelCountdown()
        sleepTask?.cancel()
        sleep = .off
        save(force: true)
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        loadedURL = nil
        playerOpen = false
        track = nil
        queue = []
        playing = false
        error = nil
        setPosition(0)
        store.setNow(nil)
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        MPNowPlayingInfoCenter.default().playbackState = .stopped
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: autoplay countdown

    private func startCountdown() {
        guard nextTrack != nil else { return }
        countdown = 3
        countdownTask?.cancel()
        countdownTask = Task { [weak self] in
            while let self, let c = self.countdown, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                if c <= 1 {
                    self.countdown = nil
                    self.next()
                    return
                }
                self.countdown = c - 1
            }
        }
    }

    func playNow() { cancelCountdown(); next() }

    func cancelCountdown() {
        countdownTask?.cancel()
        countdownTask = nil
        countdown = nil
    }

    // MARK: player events

    private func onStatus(_ st: AVPlayer.TimeControlStatus) {
        loading = st == .waitingToPlayAtSpecifiedRate
        if st == .playing { playing = true; loading = false }
    }

    private func tick(_ s: Double) {
        guard s.isFinite, track != nil, loadedURL == track?.url else { return }
        setPosition(s)
        save()
    }

    private func ended() {
        guard let t = track else { return }
        player?.pause()
        playing = false
        store.setFrac(t.slug, t.id, 1)
        store.markRead(t.slug, t.id)
        save(force: true, done: true)
        publish()
        if sleep == .endOfArticle {
            sleep = .off
            store.autoNext = true
            return
        }
        if store.autoplay && store.autoNext { startCountdown() }
    }

    private func setPosition(_ s: Double) {
        position = s
        let k = track?.sentence(at: s) ?? -1
        if k != sentence { sentence = k }
    }

    private func fail() {
        error = "This recording could not be played. Check the internet connection and try again."
        playing = false
        loading = false
        loadedURL = nil
        publish()
    }

    // MARK: remembering

    /// every 3 seconds, and on pause: what is playing, how far, and Continue on Home
    private func save(force: Bool = false, done: Bool = false) {
        guard let t = track else { return }
        let now = Date()
        if !force && now.timeIntervalSince(lastSave) < 3 { return }
        lastSave = now
        let dur = duration
        let f = done ? 1 : (dur > 0 ? min(1, max(0, position / dur)) : 0)
        store.setNow(NowPlaying(slug: t.slug, id: t.id, title: t.title, label: t.issueLong, t: position, dur: dur))
        if f > 0 { store.setFrac(t.slug, t.id, f) }
        store.setProgress(Progress(slug: t.slug, id: t.id, title: t.title, label: t.issueLong, t: done ? 0 : position, dur: dur, frac: f, min: t.minutes))
    }

    // MARK: lock screen, Control Center, headphones and CarPlay

    private func setUpRemote() {
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in MainActor.assumeIsolated { self?.play() }; return .success }
        c.pauseCommand.addTarget { [weak self] _ in MainActor.assumeIsolated { self?.pause() }; return .success }
        c.togglePlayPauseCommand.addTarget { [weak self] _ in MainActor.assumeIsolated { self?.toggle() }; return .success }
        c.skipForwardCommand.preferredIntervals = [10]
        c.skipBackwardCommand.preferredIntervals = [10]
        c.skipForwardCommand.addTarget { [weak self] _ in MainActor.assumeIsolated { self?.skip(10) }; return .success }
        c.skipBackwardCommand.addTarget { [weak self] _ in MainActor.assumeIsolated { self?.skip(-10) }; return .success }
        c.nextTrackCommand.addTarget { [weak self] _ in MainActor.assumeIsolated { self?.next() }; return .success }
        c.previousTrackCommand.addTarget { [weak self] _ in MainActor.assumeIsolated { self?.previous() }; return .success }
        c.changePlaybackPositionCommand.addTarget { [weak self] e in
            let s = (e as? MPChangePlaybackPositionCommandEvent)?.positionTime ?? 0
            MainActor.assumeIsolated { self?.seek(to: s) }
            return .success
        }
        c.changePlaybackRateCommand.supportedPlaybackRates = [0.75, 1, 1.25, 1.5, 2]
        c.changePlaybackRateCommand.addTarget { [weak self] e in
            let r = Double((e as? MPChangePlaybackRateCommandEvent)?.playbackRate ?? 1)
            MainActor.assumeIsolated { self?.setRate(r) }
            return .success
        }
    }

    private func publishItem() {
        guard let t = track else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: t.title,
            MPMediaItemPropertyArtist: t.author.isEmpty ? "Spirit of Islam" : t.author,
            MPMediaItemPropertyAlbumTitle: t.issueLong,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPMediaItemPropertyAlbumTrackNumber: t.articleIndex + 1,
            MPMediaItemPropertyAlbumTrackCount: t.articleCount,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
        ]
        if let a = art(t.slug) { info[MPMediaItemPropertyArtwork] = a }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        publish()
    }

    private func publish() {
        guard track != nil, !previewOnly else { return }
        let c = MPRemoteCommandCenter.shared()
        c.nextTrackCommand.isEnabled = nextTrack != nil
        var info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = position
        info[MPMediaItemPropertyPlaybackDuration] = duration
        info[MPNowPlayingInfoPropertyPlaybackRate] = playing ? store.rate : 0
        info[MPNowPlayingInfoPropertyDefaultPlaybackRate] = store.rate
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = playing ? .playing : .paused
    }

    /// the issue cover for the lock screen
    private func art(_ slug: String) -> MPMediaItemArtwork? {
        if let a = artwork[slug] { return a }
        guard let img = UIImage(contentsOfFile: Bundled.url("covers/\(slug).webp").path) else { return nil }
        let a = Self.artwork(img)
        artwork[slug] = a
        return a
    }

    // The system calls these from its own threads, so they are made outside the main actor.
    nonisolated private static func artwork(_ img: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: img.size) { _ in img }
    }

    nonisolated private static func watchFailure(_ item: AVPlayerItem, _ onFail: @escaping @Sendable () -> Void) -> NSKeyValueObservation {
        item.observe(\.status) { item, _ in
            if item.status == .failed { onFail() }
        }
    }

    nonisolated private static func watchStatus(_ p: AVPlayer, _ on: @escaping @Sendable (AVPlayer.TimeControlStatus) -> Void) -> NSKeyValueObservation {
        p.observe(\.timeControlStatus) { p, _ in on(p.timeControlStatus) }
    }

    // MARK: screenshots

    /// shows an article as playing without a real player (screenshots and tests)
    func preview(_ issue: IssueData, _ a: Article, at: Double, playing on: Bool = true, countdown c: Int? = nil) {
        previewOnly = true
        setQueue(issue, a)
        setPosition(at)
        playing = on
        countdown = c
    }
}
