import Foundation
import Observation

/// Where the bundled content lives: `Content/` inside the app (made by ios_app/tool/sync_content.py
/// from the website build), with the same layout as the Android app's assets.
enum Bundled {
    static let root: URL = Bundle.main.url(forResource: "Content", withExtension: nil) ?? Bundle.main.bundleURL.appending(path: "Content")

    static func url(_ path: String) -> URL { root.appending(path: path) }

    /// A path the website uses ("/assets/photos/hero.webp") -> the file inside the app ("photos/hero.webp").
    static func path(forWeb p: String) -> String {
        if p.hasPrefix("/assets/issue/") { return "content/issue/" + p.dropFirst("/assets/issue/".count) }
        if p.hasPrefix("/assets/") { return String(p.dropFirst("/assets/".count)) }
        return p
    }
}

/// Everything the app reads: the issue list, the article index and the quotes. All of it ships inside
/// the app, so it works with no internet; recordings and PDFs stream from the website.
@MainActor @Observable
final class ContentStore {
    private(set) var ready = false
    private(set) var issues: [IssueInfo] = [] // oldest first, as issues.json
    private(set) var articles: [ArticleIndex] = []
    /// slug -> (period, number, article count) from articles.json
    private(set) var issueIndex: [String: (period: String, number: Int?, count: Int)] = [:]
    private(set) var quotes: [Quote] = []
    private(set) var quotePhotos: [String] = []
    private(set) var quoteTopics: [String] = []
    @ObservationIgnored private var bySlug: [String: IssueInfo] = [:]
    @ObservationIgnored private var quranTask: Task<[QuranVerse], Never>?

    var latest: IssueInfo? { issues.last }
    func issue(_ slug: String) -> IssueInfo? { bySlug[slug] }

    func load() async {
        guard !ready else { return }
        let parsed = await Task.detached(priority: .userInitiated) { Self.parse() }.value
        issues = parsed.issues
        articles = parsed.articles
        issueIndex = parsed.index
        quotes = parsed.quotes
        quotePhotos = parsed.photos
        quoteTopics = parsed.topics
        bySlug = Dictionary(issues.map { ($0.slug, $0) }, uniquingKeysWith: { a, _ in a })
        ready = true
    }

    /// the Quran verses for Search, read the first time Search needs them
    func quran() async -> [QuranVerse] {
        if let t = quranTask { return await t.value }
        let t = Task.detached(priority: .userInitiated) { () -> [QuranVerse] in
            guard let j = Self.json("content/quran.json") as? [String: Any], let v = j["v"] as? [[Any]] else { return [] }
            return v.compactMap { l in
                guard l.count >= 4, let s = l[0] as? String, let a = l[1] as? String, let r = l[2] as? String, let t = l[3] as? String else { return nil }
                return QuranVerse(slug: s, articleID: a, ref: r, text: t)
            }
        }
        quranTask = t
        return await t.value
    }

    private struct Parsed: Sendable {
        var issues: [IssueInfo] = []
        var articles: [ArticleIndex] = []
        var index: [String: (period: String, number: Int?, count: Int)] = [:]
        var quotes: [Quote] = []
        var photos: [String] = []
        var topics: [String] = []
    }

    nonisolated static func json(_ path: String) -> Any? {
        guard let d = try? Data(contentsOf: Bundled.url(path)) else { return nil }
        return try? JSONSerialization.jsonObject(with: d)
    }

    nonisolated private static func parse() -> Parsed {
        var p = Parsed()
        if let m = json("content/issues.json") as? [String: Any], let l = m["issues"] as? [[String: Any]] {
            p.issues = l.compactMap(IssueInfo.init)
        }
        if let a = json("content/articles.json") as? [String: Any] {
            p.articles = (a["a"] as? [Any] ?? []).compactMap(ArticleIndex.init)
            for (k, v) in a["issues"] as? [String: [Any]] ?? [:] {
                p.index[k] = (v.first as? String ?? "", (v.count > 1 ? v[1] as? NSNumber : nil)?.intValue, (v.count > 2 ? v[2] as? NSNumber : nil)?.intValue ?? 0)
            }
        }
        if let q = json("content/quotes.json") as? [String: Any] {
            p.quotes = (q["quotes"] as? [[String: Any]] ?? []).compactMap(Quote.init)
            p.photos = q["photos"] as? [String] ?? []
            p.topics = q["topics"] as? [String] ?? []
        }
        return p
    }
}
