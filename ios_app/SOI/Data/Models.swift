import Foundation

/// Addresses the app links to. The website moves to spiritofislam.co.in at launch; until then the preview
/// site serves the same paths (recordings and PDFs under /media, issue pages under /issues).
enum SOIConfig {
    static let site = "https://soi-preview.pages.dev"

    /// A site path ("/media/audio/…mp3") gets the site's address; whole addresses stay as they are.
    static func abs(_ href: String) -> String {
        if href.isEmpty || href.contains("://") || href.hasPrefix("mailto:") || href.hasPrefix("tel:") { return href }
        return site + (href.hasPrefix("/") ? "" : "/") + href
    }

    static func url(_ href: String) -> URL? { URL(string: abs(href)) }
}

private let monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

/// "November–December 2026" -> "Nov–Dec 2026"
func shortPeriod(_ p: String) -> String {
    var s = p
    for m in monthNames { s = s.replacingOccurrences(of: m, with: String(m.prefix(3))) }
    return s
}

/// One article line of issues.json: [id, title, kicker, minutes, hasAudio].
struct ArticleRef: Hashable, Sendable, Identifiable {
    let id: String
    let title: String
    let kicker: String
    let minutes: Int
    let hasAudio: Bool

    init?(_ a: Any) {
        guard let l = a as? [Any], l.count >= 2, let id = l[0] as? String, let t = l[1] as? String else { return nil }
        self.id = id
        title = t
        kicker = (l.count > 2 ? l[2] as? String : nil) ?? ""
        minutes = (l.count > 3 ? (l[3] as? NSNumber)?.intValue : nil) ?? 0
        hasAudio = (l.count > 4 ? (l[4] as? NSNumber)?.intValue : nil) == 1
    }
}

struct IssueInfo: Hashable, Sendable, Identifiable {
    let slug: String
    let number: Int?
    let period: String
    let year: Int
    let articleCount: Int
    let audioCount: Int
    let quiz: Bool
    let arts: [ArticleRef]
    let line: String
    let pdf: String
    let bytes: Int

    var id: String { slug }
    var minutes: Int { arts.reduce(0) { $0 + $1.minutes } }
    /// "Issue 133 · Nov–Dec 2026"
    var label: String { (number.map { "Issue \($0) · " } ?? "") + shortPeriod(period) }
    /// "November–December"
    var months: String { period.replacingOccurrences(of: #"\s*\d{4}$"#, with: "", options: .regularExpression) }
    var cover: String { "covers/\(slug).webp" }

    init?(_ j: [String: Any]) {
        guard let slug = j["slug"] as? String else { return nil }
        self.slug = slug
        number = (j["number"] as? NSNumber)?.intValue
        period = j["period"] as? String ?? ""
        year = (j["year"] as? NSNumber)?.intValue ?? 0
        articleCount = (j["articles"] as? NSNumber)?.intValue ?? 0
        audioCount = (j["audio"] as? NSNumber)?.intValue ?? 0
        quiz = j["quiz"] as? Bool ?? false
        arts = (j["arts"] as? [Any] ?? []).compactMap(ArticleRef.init)
        line = j["line"] as? String ?? ""
        pdf = SOIConfig.abs(j["pdf"] as? String ?? "")
        bytes = (j["bytes"] as? NSNumber)?.intValue ?? 0
    }
}

/// One line of assets/articles.json "a": [slug, id, title, minutes, topics].
struct ArticleIndex: Hashable, Sendable, Identifiable {
    let slug: String
    let articleID: String
    let title: String
    let minutes: Int
    let topics: [String]
    var id: String { slug + "/" + articleID }

    init?(_ a: Any) {
        guard let l = a as? [Any], l.count >= 3, let s = l[0] as? String, let i = l[1] as? String, let t = l[2] as? String else { return nil }
        slug = s
        articleID = i
        title = t
        minutes = (l.count > 3 ? (l[3] as? NSNumber)?.intValue : nil) ?? 0
        topics = (l.count > 4 ? l[4] as? [String] : nil) ?? []
    }
}

struct Quote: Hashable, Sendable, Identifiable {
    let text: String
    let slug: String
    let number: Int?
    let period: String
    let articleID: String
    let articleTitle: String
    let kind: String
    let by: String
    /// "saying" (a saying of the Prophet ﷺ), "has" (includes one) or ""
    let hadith: String
    let ref: String
    let year: Int
    let topics: [String]
    let audio: String
    let a0: Double
    let a1: Double

    var id: String { key }
    /// the key the website and the Android app use to remember a saved quote
    var key: String { "\(slug)|\(articleID)|\(text.count)|\(text.prefix(24))" }

    init?(_ j: [String: Any]) {
        guard let t = j["t"] as? String, !t.isEmpty else { return nil }
        text = t
        slug = j["s"] as? String ?? ""
        number = (j["n"] as? NSNumber)?.intValue
        period = j["p"] as? String ?? ""
        articleID = j["a"] as? String ?? ""
        articleTitle = j["at"] as? String ?? ""
        kind = j["k"] as? String ?? ""
        by = j["by"] as? String ?? ""
        hadith = j["hd"] as? String ?? ""
        ref = j["ref"] as? String ?? ""
        year = (j["y"] as? NSNumber)?.intValue ?? 0
        topics = j["tp"] as? [String] ?? []
        audio = SOIConfig.abs(j["au"] as? String ?? "")
        a0 = (j["a0"] as? NSNumber)?.doubleValue ?? 0
        a1 = (j["a1"] as? NSNumber)?.doubleValue ?? 0
    }

    /// the text copied or shared with a quote
    var shareText: String {
        let tail = hadith == "saying"
            ? "Prophet Muhammad ﷺ" + (ref.isEmpty ? "" : " (\(ref))") + "\nShared from Spirit of Islam · "
            : "Spirit of Islam Magazine · "
        return "“\(text)”\n— " + tail + "spiritofislam.co.in"
    }
}

/// "Continue where you left": the last article read or listened to.
struct Progress: Codable, Hashable, Sendable {
    var slug: String
    var id: String
    var title: String
    var label: String
    var t: Double = 0
    var dur: Double = 0
    var frac: Double = 0
    var min: Int = 0
}

/// A Quran verse quoted in an article (assets/quran.json "v": [slug, articleId, "41:34", text]).
struct QuranVerse: Hashable, Sendable {
    let slug: String
    let articleID: String
    let ref: String
    let text: String
}
