import AVFoundation
import Observation

/// Plays a short part of a recording (a quote read aloud), streamed from the website.
/// The full player with the lock screen and read-along comes with the reader.
@MainActor @Observable
final class ClipPlayer {
    private(set) var playing: String?
    @ObservationIgnored private var player: AVPlayer?
    @ObservationIgnored private var boundary: Any?
    @ObservationIgnored private var ended: NSObjectProtocol?

    func toggle(id: String, url: URL, from: Double, to: Double) {
        if playing == id { stop(); return }
        stop()
        try? AVAudioSession.sharedInstance().setActive(true)
        let p = AVPlayer(url: url)
        if from > 0 { p.seek(to: CMTime(seconds: from, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero) }
        if to > from {
            boundary = p.addBoundaryTimeObserver(forTimes: [NSValue(time: CMTime(seconds: to, preferredTimescale: 600))], queue: .main) { [weak self] in
                MainActor.assumeIsolated { self?.stop() }
            }
        }
        ended = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: p.currentItem, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.stop() }
        }
        p.play()
        player = p
        playing = id
    }

    func stop() {
        if let b = boundary { player?.removeTimeObserver(b) }
        if let e = ended { NotificationCenter.default.removeObserver(e) }
        boundary = nil
        ended = nil
        player?.pause()
        player = nil
        playing = nil
    }
}
