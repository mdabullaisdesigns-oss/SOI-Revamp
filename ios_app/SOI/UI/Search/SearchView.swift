import SwiftUI

enum SearchKind: String, CaseIterable, Hashable {
    case articles, issues, quran, quotes

    var name: String {
        switch self {
        case .articles: "Articles"
        case .issues: "Issues"
        case .quran: "Quran verses"
        case .quotes: "Quotes"
        }
    }

    var line: String {
        switch self {
        case .articles: "Every article since 2013"
        case .issues: "All magazine issues"
        case .quran: "Verses quoted in the magazine"
        case .quotes: "Wisdom to keep and share"
        }
    }
}

/// One search for articles, issues, Quran verses and quotes. Empty, it shows the four collections and a
/// few words to try; a collection opens on its own.
struct SearchView: View {
    var scope: SearchKind?
    var query: String?

    @Environment(ContentStore.self) private var content
    @Environment(Router.self) private var router
    @State private var text = ""
    @State private var q = ""
    @State private var kind: SearchKind?
    @State private var quran: [QuranVerse] = []
    @State private var results: [SearchKind: [SearchHit]] = [:]
    @State private var presented = true

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                if q.isEmpty && kind == nil {
                    label("Showing all")
                    ForEach(SearchKind.allCases, id: \.self) { k in
                        CollectionCard(kind: k, count: count(k), images: fan(k)) { withAnimation(.soiSnappy) { kind = k } }
                    }
                    label("Try")
                    FlowRow(spacing: 8) {
                        ForEach(tries, id: \.self) { t in
                            Button { text = t; q = t } label: {
                                Text(t)
                                    .font(.jakarta(13, .bold, relativeTo: .footnote))
                                    .foregroundStyle(Color.soiAccent)
                                    .padding(.horizontal, 14)
                                    .frame(minHeight: 36)
                                    .background(Color.soiAccent.opacity(0.12), in: .capsule)
                            }
                            .buttonStyle(.press)
                            .accessibilityLabel("Search \(t)")
                        }
                    }
                } else {
                    let kinds = kind.map { [$0] } ?? SearchKind.allCases
                    let shown = kinds.filter { kind != nil || !(results[$0] ?? []).isEmpty }
                    if shown.isEmpty {
                        none("Nothing found for “\(q)”. Try fewer words.")
                    }
                    ForEach(shown, id: \.self) { k in
                        let r = results[k] ?? []
                        let lim = kind == nil ? 4 : 80
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(k.name).font(.cita(20, relativeTo: .title3)).foregroundStyle(Color.soiInk).accessibilityAddTraits(.isHeader)
                            Text(r.count.formatted()).font(.jakarta(12, .bold, relativeTo: .caption)).foregroundStyle(Color.soiMuted)
                            Spacer()
                            if kind == nil && r.count > lim {
                                Button("See all") { withAnimation(.soiSnappy) { kind = k } }
                                    .font(.jakarta(13, .bold, relativeTo: .footnote))
                                    .foregroundStyle(Color.soiAccent)
                                    .accessibilityLabel("See all \(k.name)")
                            }
                        }
                        .padding(.top, 14)
                        .padding(.bottom, 2)
                        if r.isEmpty { none("Nothing found.") }
                        ForEach(r.prefix(lim)) { h in ResultRow(hit: h) }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Color.soiBackground)
        .navigationTitle(kind?.name ?? "Search")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(kind != nil)
        .toolbar {
            if kind != nil {
                ToolbarItem(placement: .topBarLeading) {
                    Button { withAnimation(.soiSnappy) { kind = nil } } label: { Image(systemName: "chevron.left") }
                        .accessibilityLabel("All results")
                }
            }
        }
        .searchable(text: $text, isPresented: $presented, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: kind.map { "Search \($0.name.lowercased())" } ?? "Articles, issues, Quran 2:255, quotes")
        .onChange(of: text) { _, v in
            Task {
                try? await Task.sleep(for: .milliseconds(160))
                if text == v { q = v.trimmingCharacters(in: .whitespaces) }
            }
        }
        .task(id: "\(q)|\(kind?.rawValue ?? "")|\(quran.count)") { results = find() }
        .task {
            kind = kind ?? scope
            if let query, text.isEmpty { text = query; q = query }
            presented = scope == nil && query == nil && !UITest.on
            quran = await content.quran()
        }
    }

    private var tries: [String] {
        ["patience", "gratitude", "41:34", "peace of mind"] + (content.latest.map { [$0.period] } ?? []) + ["hereafter"]
    }

    private func count(_ k: SearchKind) -> Int? {
        switch k {
        case .articles: content.articles.count
        case .issues: nil // a total number of issues goes out of date with every new issue
        case .quran: quran.count
        case .quotes: content.quotes.count
        }
    }

    private func fan(_ k: SearchKind) -> [String] {
        switch k {
        case .articles: [4, 9, 15].map { natureAsset(String(format: "n%02d", $0), small: true) }
        case .issues: content.issues.suffix(3).map { "covers/\($0.slug).webp" }
        case .quran: [21, 27, 32].map { natureAsset(String(format: "n%02d", $0), small: true) }
        case .quotes: [41, 45, 48].map { natureAsset(String(format: "n%02d", $0), small: true) }
        }
    }

    private func label(_ t: String) -> some View {
        Text(t).font(.jakarta(12, .bold, relativeTo: .caption)).foregroundStyle(Color.soiMuted).padding(.top, 14)
    }

    private func none(_ t: String) -> some View {
        Text(t).font(.jakarta(14, relativeTo: .body)).foregroundStyle(Color.soiMuted).padding(.vertical, 10)
    }

    // MARK: finding

    private func find() -> [SearchKind: [SearchHit]] {
        let w = q.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        guard !w.isEmpty || kind != nil else { return [:] }
        var out: [SearchKind: [SearchHit]] = [:]
        for k in kind.map({ [$0] }) ?? SearchKind.allCases {
            out[k] = hits(k, w)
        }
        return out
    }

    private func has(_ h: String, _ w: [String]) -> Bool {
        let l = h.lowercased()
        return w.allSatisfy { l.contains($0) }
    }

    private func hits(_ k: SearchKind, _ w: [String]) -> [SearchHit] {
        switch k {
        case .articles:
            let a = w.isEmpty ? content.articles : content.articles.filter { has("\($0.title) \($0.topics.joined(separator: " "))", w) }
            return a.reversed().map { x in
                SearchHit(id: "a\(x.id)", cover: x.slug, title: x.title,
                          sub: "\(content.issueIndex[x.slug]?.period ?? "") · \(x.minutes) min", route: .issue(slug: x.slug, article: x.articleID))
            }
        case .issues:
            // "nov-dec 2015", "sept 2019", "issue 120": the start of each word is enough
            let split: (String) -> [String] = { s in
                s.lowercased().replacingOccurrences(of: #"[-–—,./]"#, with: " ", options: .regularExpression)
                    .split(whereSeparator: \.isWhitespace).map { $0 == "sept" ? "sep" : String($0) }
            }
            let qw = split(q)
            let l = qw.isEmpty ? content.issues : content.issues.filter { x in
                let hw = split("\(x.period) issue no \(x.number.map { String($0) } ?? "") \(x.year)")
                return qw.allSatisfy { y in hw.contains { $0.hasPrefix(y) } }
            }
            return l.reversed().map { x in
                SearchHit(id: "i\(x.slug)", cover: x.slug, title: x.period,
                          sub: (x.number.map { "Issue \($0) · " } ?? "") + "\(x.articleCount) articles", route: .issue(slug: x.slug))
            }
        case .quran:
            var v = quran
            if !w.isEmpty {
                if let m = q.firstMatch(of: /^(\d{1,3})\s*[:.]\s*(\d{1,3})?$/) {
                    let s = String(m.output.1)
                    if let a = m.output.2.map(String.init) {
                        v = v.filter { $0.ref == "\(s):\(a)" || $0.ref.hasPrefix("\(s):\(a)-") }
                    } else {
                        v = v.filter { $0.ref.split(separator: ":").first.map(String.init) == s }
                    }
                } else {
                    v = v.filter { has("\($0.text) quran \($0.ref)", w) }
                }
            }
            return v.enumerated().map { i, x in
                SearchHit(id: "q\(i)", tile: x.ref, title: x.text,
                          sub: "Quran \(x.ref) · \(content.issueIndex[x.slug]?.period ?? "")", route: .issue(slug: x.slug, article: x.articleID))
            }
        case .quotes:
            let l = w.isEmpty ? content.quotes : content.quotes.filter { has("\($0.text) \($0.articleTitle)", w) }
            return l.map { x in
                SearchHit(id: "o\(x.id)", tile: "❝", title: x.text.replacingOccurrences(of: #"^["“]|["”]$"#, with: "", options: .regularExpression),
                          sub: "\(x.articleTitle) · \(x.period)", route: .quotes(x.text))
            }
        }
    }
}

struct SearchHit: Identifiable, Hashable {
    let id: String
    var cover: String?
    var tile: String?
    let title: String
    let sub: String
    let route: Route
}

private struct ResultRow: View {
    let hit: SearchHit
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.go(hit.route) } label: {
            HStack(spacing: 12) {
                if let c = hit.cover {
                    Cover(slug: c, width: 40, radius: 4, shadow: false)
                } else {
                    Text(hit.tile ?? "")
                        .font(.jakarta((hit.tile?.count ?? 0) > 5 ? 9.5 : 11, .heavy, relativeTo: .caption2))
                        .foregroundStyle(Color.soiAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: 40, height: 40)
                        .background(Color.soiAccent.opacity(0.08), in: .rect(cornerRadius: 12))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(hit.title)
                        .font(.cita(16, relativeTo: .headline))
                        .foregroundStyle(Color.soiInk)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                    Text(hit.sub).font(.jakarta(11.5, relativeTo: .caption)).foregroundStyle(Color.soiMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(10)
            .background(Color.soiCard, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .combine)
    }
}

/// one of the four collections, with three pictures fanned out on the right
private struct CollectionCard: View {
    let kind: SearchKind
    let count: Int?
    let images: [String]
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .leading) {
                ZStack(alignment: .trailing) {
                    ForEach(Array(images.prefix(3).enumerated()), id: \.offset) { k, img in
                        Photo(img, maxPixel: 230)
                            .frame(width: 74, height: 104)
                            .clipShape(.rect(cornerRadius: 8))
                            .shadow(color: .black.opacity(0.3), radius: 10, y: 8)
                            .rotationEffect(.degrees([-9.0, -2, 7][k]))
                            .offset(x: -[72.0, 36, 0][k])
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 14)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.name).font(.cita(21, relativeTo: .title2)).foregroundStyle(Color.soiInk)
                    Text(kind.line).font(.jakarta(12, relativeTo: .caption)).foregroundStyle(Color.soiMuted)
                    Spacer().frame(height: 18)
                    Text(count.map { $0.formatted() } ?? "Every issue")
                        .font(.jakarta(12, .heavy, relativeTo: .caption)).foregroundStyle(Color.soiOlive)
                }
                .padding(.leading, 16)
                .padding(.trailing, 170)
            }
            .frame(height: 150)
            .background(Color.soiCard, in: .rect(cornerRadius: 22))
            .clipShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(count.map { "\(kind.name), \($0)" } ?? kind.name)
        .accessibilityAddTraits(.isButton)
    }
}
