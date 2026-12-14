import Foundation
import Observation

/// What the app remembers on this device. The keys are the website's and the Android app's
/// (soiProgress, soiRead, …) so the apps stay easy to compare. Kept in the App Group, so the
/// widgets read the same progress and quotes.
@MainActor @Observable
final class Store {
    static let appGroup = "group.in.co.spiritofislam.app"

    @ObservationIgnored let defaults: UserDefaults

    private(set) var progress: Progress?
    /// articles read: {slug: {id: milliseconds}}
    private(set) var read: [String: [String: Int]] = [:]
    private(set) var quoteDay = ""
    private(set) var quizDay = ""
    private(set) var gems = 0
    private(set) var savedQuoteTexts: [[String: String]] = []
    private(set) var videosWatched: Set<String> = []
    private(set) var offlineIssues: Set<String> = []
    private(set) var welcomed = false
    private(set) var account: Account?
    /// how far each article was read or heard: {slug: {id: 0...1}}
    private(set) var artFrac: [String: [String: Double]] = [:]
    /// what is playing, or was playing last
    private(set) var now: NowPlaying?
    var rate: Double = 1 { didSet { defaults.set(rate, forKey: "soiRate") } }
    var autoplay = true { didSet { defaults.set(autoplay ? 1 : 0, forKey: "soiAutoplay") } }
    /// false after "Sleep: end of this article", so the next article does not start
    var autoNext = true { didSet { defaults.set(autoNext ? 1 : 0, forKey: "soiAutoNext") } }
    /// read along: the page follows the voice and the sentence being read is marked
    var readAlong = true { didSet { defaults.set(readAlong ? "1" : "0", forKey: "soiAudioFollow") } }
    /// the full player shows the words instead of the cards
    var playerWords = false { didSet { defaults.set(playerWords ? 1 : 0, forKey: "soiReadAlong") } }

    init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: Store.appGroup) ?? .standard
        reload()
    }

    func reload() {
        progress = decode(Progress.self, "soiProgress")
        read = decode([String: [String: Int]].self, "soiRead") ?? [:]
        quoteDay = defaults.string(forKey: "soiQuoteDay") ?? ""
        quizDay = defaults.string(forKey: "soiQuizDay") ?? ""
        gems = decode(Int.self, "soiGems") ?? 0
        savedQuoteTexts = decode([[String: String]].self, "soiSavedQuotes") ?? []
        videosWatched = Set(decode([String].self, "soiVideosSeen") ?? [])
        offlineIssues = Set(decode([String].self, "soiOffline") ?? [])
        welcomed = defaults.bool(forKey: "soiWelcomed")
        account = decode(Account.self, "soiAccount")
        artFrac = decode([String: [String: Double]].self, "soiArtFrac") ?? [:]
        now = decode(NowPlaying.self, "soiNow")
        rate = defaults.object(forKey: "soiRate") == nil ? 1 : defaults.double(forKey: "soiRate")
        autoplay = defaults.object(forKey: "soiAutoplay") == nil ? true : defaults.integer(forKey: "soiAutoplay") != 0
        autoNext = defaults.object(forKey: "soiAutoNext") == nil ? true : defaults.integer(forKey: "soiAutoNext") != 0
        readAlong = defaults.string(forKey: "soiAudioFollow") != "0"
        playerWords = defaults.integer(forKey: "soiReadAlong") != 0
    }

    private func decode<T: Decodable>(_ t: T.Type, _ key: String) -> T? {
        guard let s = defaults.string(forKey: key), let d = s.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(T.self, from: d)
    }

    private func encode<T: Encodable>(_ v: T?, _ key: String) {
        guard let v, let d = try? JSONEncoder().encode(v), let s = String(data: d, encoding: .utf8) else {
            defaults.removeObject(forKey: key)
            return
        }
        defaults.set(s, forKey: key)
    }

    /// "2026-12-14": the day in UTC, as the website keeps it
    nonisolated static func dayKey(_ d: Date = Clock.now) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withFullDate]
        return f.string(from: d)
    }

    // MARK: progress and reading

    func setProgress(_ p: Progress?) {
        progress = p
        encode(p, "soiProgress")
    }

    func readCount(_ slug: String) -> Int { read[slug]?.count ?? 0 }
    func isRead(_ slug: String, _ id: String) -> Bool { read[slug]?[id] != nil }

    func markRead(_ slug: String, _ id: String) {
        guard read[slug]?[id] == nil else { return }
        read[slug, default: [:]][id] = Int(Clock.now.timeIntervalSince1970 * 1000)
        encode(read, "soiRead")
    }

    func frac(_ slug: String, _ id: String) -> Double { artFrac[slug]?[id] ?? 0 }

    /// keeps the furthest point reached
    func setFrac(_ slug: String, _ id: String, _ f: Double) {
        let v = (f * 100).rounded() / 100
        guard v > frac(slug, id) else { return }
        artFrac[slug, default: [:]][id] = v
        encode(artFrac, "soiArtFrac")
    }

    func setNow(_ n: NowPlaying?) {
        now = n
        encode(n, "soiNow")
    }

    var readToday: Bool {
        let k = Store.dayKey()
        return read.values.contains { $0.values.contains { Store.dayKey(Date(timeIntervalSince1970: Double($0) / 1000)) == k } }
    }

    // MARK: quotes

    func hasQuote(_ q: Quote) -> Bool { savedQuoteTexts.contains { $0["t"] == q.text } }

    /// returns true when the quote is now saved
    @discardableResult
    func toggleQuote(_ q: Quote) -> Bool {
        if hasQuote(q) {
            savedQuoteTexts.removeAll { $0["t"] == q.text }
        } else {
            savedQuoteTexts.insert(["t": q.text, "s": q.slug, "a": q.articleID, "at": q.articleTitle, "p": q.period, "n": q.number.map(String.init) ?? ""], at: 0)
        }
        encode(savedQuoteTexts, "soiSavedQuotes")
        return hasQuote(q)
    }

    func setQuoteDay() {
        quoteDay = Store.dayKey()
        defaults.set(quoteDay, forKey: "soiQuoteDay")
    }

    // MARK: small marks

    /// which greeting line to show; moves on each time Home opens
    func takeGreetN() -> Int {
        let k = defaults.integer(forKey: "soiGreetN")
        defaults.set(k + 1, forKey: "soiGreetN")
        return k
    }

    func markVideo(_ name: String) {
        videosWatched.insert(name)
        encode(Array(videosWatched), "soiVideosSeen")
    }

    func setWelcomed() {
        welcomed = true
        defaults.set(true, forKey: "soiWelcomed")
    }

    var signedIn: Bool { account != nil }
}

/// what is playing or was playing last
struct NowPlaying: Codable, Hashable, Sendable {
    var slug: String
    var id: String
    var title: String
    var label: String
    var t: Double
    var dur: Double
}

struct Account: Codable, Hashable, Sendable {
    var name: String
    var email: String
    var photo: String?
    var since: Date?
}

/// The time the app goes by. UI tests fix it (`-SOI_NOW 2026-12-12T08:30:00`), so screenshots show the morning sky.
enum Clock {
    static var now: Date {
        if let s = UserDefaults.standard.string(forKey: "SOI_NOW") {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
            if let d = f.date(from: s) { return d }
        }
        return Date()
    }
}
