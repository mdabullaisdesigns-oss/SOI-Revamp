import Foundation

/// One issue in full: every article's text, its recording and its quiz, read from
/// `content/issue/<slug>.json` (written by site/app_data.py from the website build).

/// A piece of text with one look: the sentence it belongs to (`s`, -1 when it is not read aloud),
/// bold, italic, a reference or a link.
struct Run: Hashable, Sendable {
    let text: String
    let s: Int
    let bold: Bool
    let italic: Bool
    let ref: Bool
    let link: Bool
    let href: String

    init(_ a: [Any]) {
        text = a.first as? String ?? ""
        s = (a.count > 1 ? (a[1] as? NSNumber)?.intValue : nil) ?? -1
        let st = (a.count > 2 ? a[2] as? String : nil) ?? ""
        bold = st.contains("b")
        italic = st.contains("i")
        ref = st.contains("r")
        link = st.contains("a")
        href = (a.count > 3 ? a[3] as? String : nil) ?? ""
    }
}

/// A line of text (`runs`) or a box that holds other blocks (`kids`).
struct Block: Hashable, Sendable {
    let kind: String
    let runs: [Run]
    let kids: [Block]
    let label: String
    let ordered: Bool
    let img: String
    let alt: String
    let by: String

    var isBox: Bool { !kids.isEmpty }

    init(_ j: [String: Any]) {
        kind = j["k"] as? String ?? "p"
        runs = (j["r"] as? [[Any]] ?? []).map(Run.init)
        kids = (j["b"] as? [[String: Any]] ?? []).map(Block.init)
        label = j["l"] as? String ?? ""
        ordered = j["o"] as? Bool ?? false
        img = j["img"] as? String ?? ""
        alt = j["alt"] as? String ?? ""
        by = j["by"] as? String ?? ""
    }

    /// every sentence number inside this block
    var sentences: ClosedRange<Int>? {
        var lo = -1, hi = -1
        func walk(_ b: Block) {
            for r in b.runs where r.s >= 0 {
                if lo < 0 || r.s < lo { lo = r.s }
                if r.s > hi { hi = r.s }
            }
            b.kids.forEach(walk)
        }
        walk(self)
        return lo < 0 ? nil : lo...hi
    }
}

struct Article: Hashable, Sendable, Identifiable {
    let id: String
    let num: String
    let kicker: String
    let title: String
    let author: String
    let readMin: String
    let audio: URL?
    let dur: Double
    /// when each sentence starts, in seconds
    let starts: [Double]
    let blocks: [Block]
    /// place in the issue, from 0
    let index: Int

    var hasAudio: Bool { audio != nil }

    /// minutes to listen (at least 1)
    var listenMin: Int { dur > 0 ? max(1, Int((dur / 60).rounded())) : 0 }

    /// minutes shown on the card: listening time, or the reading time from the article's line
    var minutes: Int { hasAudio ? listenMin : Int(readMin.filter(\.isNumber)) ?? 0 }

    init(_ j: [String: Any], index: Int) {
        id = j["id"] as? String ?? ""
        num = j["num"] as? String ?? String(format: "%02d", index + 1)
        kicker = j["kicker"] as? String ?? ""
        title = j["title"] as? String ?? ""
        let meta = j["meta"] as? [String] ?? []
        author = meta.first ?? ""
        readMin = meta.count > 1 ? meta[1] : ""
        let a = j["audio"] as? String ?? ""
        audio = a.isEmpty ? nil : SOIConfig.url(a)
        dur = (j["dur"] as? NSNumber)?.doubleValue ?? 0
        starts = (j["s"] as? [Any] ?? []).map { ($0 as? NSNumber)?.doubleValue ?? 0 }
        blocks = (j["b"] as? [[String: Any]] ?? []).map(Block.init)
        self.index = index
    }

    /// the sentence being read at `t` seconds (-1 before the first)
    func sentence(at t: Double) -> Int { Article.sentence(in: starts, at: t) }

    nonisolated static func sentence(in starts: [Double], at t: Double) -> Int {
        guard let first = starts.first, t >= first - 0.05 else { return -1 }
        var lo = 0, hi = starts.count - 1
        while lo < hi {
            let mid = (lo + hi + 1) >> 1
            if starts[mid] <= t + 0.05 { lo = mid } else { hi = mid - 1 }
        }
        return lo
    }

    /// the plain text of each sentence, for the full player's read-along
    var sentenceTexts: [String] {
        var out = Array(repeating: "", count: starts.count)
        func walk(_ b: Block) {
            for r in b.runs where r.s >= 0 && r.s < out.count { out[r.s] += r.text == "\n" ? " " : r.text }
            b.kids.forEach(walk)
        }
        blocks.forEach(walk)
        return out.map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
    }
}

struct QuizQuestion: Hashable, Sendable {
    let q: String
    /// (answer, explanation)
    let options: [Option]
    let answer: Int
    let article: String
    let link: String
    let rationale: String
    let page: Int?

    struct Option: Hashable, Sendable {
        let text: String
        let why: String
    }
}

struct IssueData: Hashable, Sendable, Identifiable {
    let slug: String
    let number: Int?
    let period: String
    let label: String
    let pdf: String
    let articles: [Article]
    let quiz: [QuizQuestion]
    let quizSeconds: Int

    var id: String { slug }
    var withAudio: [Article] { articles.filter(\.hasAudio) }
    func article(_ id: String) -> Article? { articles.first { $0.id == id } }

    init?(_ j: [String: Any]) {
        guard let slug = j["slug"] as? String, let arts = j["articles"] as? [[String: Any]] else { return nil }
        self.slug = slug
        number = (j["number"] as? NSNumber)?.intValue
        period = j["period"] as? String ?? ""
        label = j["label"] as? String ?? ""
        let p = j["pdf"] as? String ?? ""
        pdf = p.isEmpty ? "" : SOIConfig.abs(p)
        articles = arts.enumerated().map { Article($1, index: $0) }
        let qz = j["quiz"] as? [String: Any]
        quiz = (qz?["questions"] as? [[String: Any]] ?? []).map { q in
            QuizQuestion(
                q: q["q"] as? String ?? "",
                options: (q["options"] as? [[Any]] ?? []).map { o in
                    QuizQuestion.Option(text: o.first as? String ?? "", why: (o.count > 1 ? o[1] as? String : nil) ?? "")
                },
                answer: (q["answer"] as? NSNumber)?.intValue ?? 0,
                article: q["article"] as? String ?? "",
                link: q["link"] as? String ?? "",
                rationale: q["rationale"] as? String ?? "",
                page: (q["page"] as? NSNumber)?.intValue
            )
        }
        quizSeconds = (qz?["seconds"] as? NSNumber)?.intValue ?? 30
    }

    /// "Spirit of Islam · 2026"
    var year: String {
        period.firstMatch(of: /(19|20)\d\d/).map { String($0.output.0) } ?? ""
    }
}

/// Reads issues when they are first opened and keeps the last few in memory.
@MainActor
final class IssueLoader {
    static let shared = IssueLoader()
    private var cache: [String: IssueData] = [:]
    private var order: [String] = []
    private var running: [String: Task<IssueData?, Never>] = [:]

    /// already read, for the first frame of a page
    func ready(_ slug: String) -> IssueData? { cache[slug] }

    func load(_ slug: String) async -> IssueData? {
        if let d = cache[slug] { return d }
        if let t = running[slug] { return await t.value }
        let t = Task.detached(priority: .userInitiated) { () -> IssueData? in
            guard let j = ContentStore.json("content/issue/\(slug).json") as? [String: Any] else { return nil }
            return IssueData(j)
        }
        running[slug] = t
        let d = await t.value
        running[slug] = nil
        if let d {
            cache[slug] = d
            order.append(slug)
            if order.count > 6 { cache[order.removeFirst()] = nil }
        }
        return d
    }
}
