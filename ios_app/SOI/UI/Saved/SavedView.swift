import SwiftUI
import SwiftData

/// Saved: every issue on this phone with how far each was read, the articles kept with Save, and the
/// quotes kept from the quotes library.
struct SavedView: View {
    enum Part: String, CaseIterable, Identifiable {
        case issues = "Issues", articles = "Articles", quotes = "Quotes"
        var id: Self { self }
    }

    @Environment(ContentStore.self) private var content
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var size
    @Query(sort: \SavedArticle.at, order: .reverse) private var articles: [SavedArticle]
    @SceneStorage("soiSavedPart") private var part: Part = .issues

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Picker("Show", selection: $part.animation(.soiSnappy)) {
                    ForEach(Part.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.top, 6)
                .padding(.bottom, 18)

                switch part {
                case .issues: issues
                case .articles: articleList
                case .quotes: quoteList
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(Color.soiBackground)
        .navigationTitle("Saved")
        .navigationBarTitleDisplayMode(.large)
        .sensoryFeedback(.selection, trigger: part)
    }

    // MARK: issues

    private var issues: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Every issue is on this phone, ready to read offline")
                .font(.jakarta(13, relativeTo: .footnote))
                .foregroundStyle(Color.soiMuted)
            RecordingsRow()
            LazyVGrid(columns: [GridItem(.adaptive(minimum: size == .regular ? 170 : 140), spacing: 16, alignment: .top)], spacing: 18) {
                ForEach(content.issues.reversed()) { i in
                    IssueTile(issue: i, read: store.readCount(i.slug))
                }
            }
            .padding(.top, 4)
        }
    }

    // MARK: articles

    @ViewBuilder
    private var articleList: some View {
        if articles.isEmpty {
            Empty(lead: "No articles saved yet. Open any article and press ", bold: "Save", tail: " under its title.")
        } else {
            LazyVStack(spacing: 12) {
                ForEach(articles) { a in
                    SavedArticleRow(a: a)
                        .contextMenu {
                            Button("Remove from Saved", systemImage: "bookmark.slash", role: .destructive) {
                                withAnimation(.soiSnappy) { context.delete(a) }
                                try? context.save()
                            }
                        }
                }
            }
        }
    }

    // MARK: quotes

    @ViewBuilder
    private var quoteList: some View {
        let l = store.savedQuoteTexts
        if l.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Empty(lead: "No quotes saved yet. Press ", bold: "Save", tail: " on any quote in the quotes library.")
                Button { router.go(.quotes()) } label: {
                    Text("Open the quotes library")
                        .font(.jakarta(13.5, .bold, relativeTo: .subheadline))
                        .foregroundStyle(Color.soiOnAccent)
                        .padding(.horizontal, 18).frame(minHeight: 44)
                        .background(Color.soiAccent, in: .capsule)
                }
                .buttonStyle(.press)
            }
        } else {
            LazyVStack(spacing: 12) {
                ForEach(Indexed.list(l)) { x in
                    SavedQuoteCard(q: x.value, light: x.id % 2 == 1)
                }
            }
        }
    }
}

/// A cover with "Offline", the issue's months, and how much of it was read.
private struct IssueTile: View {
    let issue: IssueInfo
    let read: Int
    @Environment(Router.self) private var router

    var body: some View {
        let tot = max(1, issue.articleCount)
        let frac = min(1, Double(read) / Double(tot))
        let status = read >= tot ? "Finished" : read > 0 ? "\(read) of \(tot) read" : "Not started"
        Button { router.go(.issue(slug: issue.slug)) } label: {
            VStack(alignment: .leading, spacing: 8) {
                Color.soiTeal
                    .aspectRatio(600 / 850, contentMode: .fit)
                    .overlay { Photo(issue.cover, maxPixel: 520) }
                    .clipShape(.rect(cornerRadius: 14))
                    .overlay(alignment: .bottomLeading) {
                        Text("Offline")
                            .font(.jakarta(11, .bold, relativeTo: .caption2))
                            .foregroundStyle(Color.soiTealDark)
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .background(.white, in: .capsule)
                            .padding(8)
                    }
                    .shadow(color: Color(hex: 0x10262F).opacity(0.25), radius: 12, y: 8)
                Text(shortPeriod(issue.period))
                    .font(.jakarta(15, .bold, relativeTo: .subheadline))
                    .foregroundStyle(Color.soiInk)
                    .lineLimit(1)
                    .padding(.top, 2)
                ProgressLine(value: frac, fill: .soiAccent)
                Text(status)
                    .font(.jakarta(12, relativeTo: .caption))
                    .foregroundStyle(Color.soiMuted)
            }
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(issue.label), \(status)")
        .accessibilityAddTraits(.isButton)
    }
}

private struct SavedArticleRow: View {
    let a: SavedArticle
    @Environment(Router.self) private var router

    var body: some View {
        let sub = [a.label, a.minutes > 0 ? "\(a.minutes) min" : "", a.audio ? "audio" : ""].filter { !$0.isEmpty }.joined(separator: " · ")
        Button { router.go(.issue(slug: a.slug, article: a.article)) } label: {
            HStack(spacing: 12) {
                Cover(slug: a.slug, width: 56, radius: 8, shadow: false)
                VStack(alignment: .leading, spacing: 4) {
                    Text(a.title)
                        .font(.cita(17, bold: true, relativeTo: .headline))
                        .foregroundStyle(Color.soiInk)
                        .multilineTextAlignment(.leading)
                    Text(sub)
                        .font(.jakarta(12, relativeTo: .caption))
                        .foregroundStyle(Color.soiMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .background(Color.soiCard, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.soiLine))
        }
        .buttonStyle(.press(0.985))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the article. Touch and hold to remove it")
    }
}

private struct SavedQuoteCard: View {
    let q: [String: String]
    let light: Bool
    @Environment(Router.self) private var router

    var body: some View {
        let text = q["t"] ?? ""
        let n = q["n"] ?? ""
        let meta = [q["at"] ?? "", n.isEmpty ? "" : "Issue \(n)"].filter { !$0.isEmpty }.joined(separator: " · ")
        Button { router.go(.issue(slug: q["s"] ?? "", article: q["a"])) } label: {
            VStack(alignment: .leading, spacing: 10) {
                Text("“\(text)”")
                    .font(.cita(19, relativeTo: .title3))
                    .foregroundStyle(light ? Color.soiTealDark : .white)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(meta)
                    .font(.jakarta(12, relativeTo: .caption))
                    .foregroundStyle(light ? Color(hex: 0x53656D) : Color.soiGold)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(light ? Color.soiCream : Color.soiTeal, in: .rect(cornerRadius: 18))
        }
        .buttonStyle(.press(0.985))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the article it comes from")
    }
}

private struct Empty: View {
    let lead: String
    let bold: String
    let tail: String

    var body: some View {
        Text("\(lead)\(Text(bold).bold().foregroundStyle(Color.soiInk))\(tail)")
            .font(.jakarta(15, relativeTo: .body))
            .foregroundStyle(Color.soiMuted)
            .lineSpacing(5)
            .padding(.top, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// "3 recordings on this phone · 6.2 MB" → Downloads
private struct RecordingsRow: View {
    @Environment(Downloads.self) private var downloads
    @Environment(Router.self) private var router

    var body: some View {
        let n = downloads.done.count
        Button { router.go(.downloads) } label: {
            HStack(spacing: 10) {
                Image(systemName: "headphones")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.soiAccent)
                Text(n == 0 ? "Recordings for offline listening" : "\(n) recording\(n == 1 ? "" : "s") on this phone · \(sizeLabel(downloads.totalBytes))")
                    .font(.jakarta(13.5, .bold, relativeTo: .subheadline))
                    .foregroundStyle(Color.soiInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.soiMuted)
            }
            .padding(.leading, 14).padding(.trailing, 12).padding(.vertical, 12)
            .background(Color.soiCard, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.press)
        .accessibilityLabel("Downloads. \(n) recordings on this phone")
    }
}
