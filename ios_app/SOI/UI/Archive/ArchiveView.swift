import SwiftUI

/// Archive: search, the year chips that follow the page and stay under the title bar, the newest issue,
/// then a sideways row of covers for each year.
struct ArchiveView: View {
    var year: Int?

    @Environment(ContentStore.self) private var content
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var on: Int?
    @State private var passed: Set<Int> = []
    @State private var jumping = false
    @State private var photos = PhotoPicker()

    var body: some View {
        let byYear = Dictionary(grouping: content.issues, by: \.year)
        let years = byYear.keys.sorted(by: >)
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                    head(first: years.last)
                    Section {
                        if let latest = content.latest {
                            rowHead("Featured", side: "Latest")
                            Featured(issue: latest, photo: photos.path("issue\(latest.slug)"))
                                .padding(.horizontal, 16)
                        }
                        ForEach(years, id: \.self) { y in
                            let list = Array((byYear[y] ?? []).reversed())
                            rowHead("\(y)", side: list.count == 1 ? "1 issue" : "\(list.count) issues")
                                .id(y)
                                .onGeometryChange(for: Bool.self) { g in g.frame(in: .scrollView).minY < 150 } action: { p in
                                    if p { passed.insert(y) } else { passed.remove(y) }
                                    if !jumping { on = passed.min() ?? years.first }
                                }
                            ScrollView(.horizontal) {
                                LazyHStack(alignment: .top, spacing: 12) {
                                    ForEach(list) { x in
                                        ArchiveCover(issue: x, readFrac: x.articleCount > 0 ? min(1, Double(store.readCount(x.slug)) / Double(x.articleCount)) : 0)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.bottom, 6)
                            }
                            .scrollIndicators(.hidden)
                        }
                    } header: {
                        YearChips(years: years, on: on ?? years.first) { y in jump(y, proxy: proxy) }
                    }
                }
                .padding(.bottom, 30)
                .frame(maxWidth: 1000)
                .frame(maxWidth: .infinity)
            }
            .background(Color.soiBackground)
            .navigationTitle("Archive")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if let year { try? await Task.sleep(for: .milliseconds(150)); jump(year, proxy: proxy, animate: false) }
            }
        }
    }

    private func head(first: Int?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: first.map { "Every issue since \(String($0))" } ?? "Every issue")
                .font(.cita(28, relativeTo: .largeTitle))
                .foregroundStyle(Color.soiInk)
                .accessibilityAddTraits(.isHeader)
            Button { router.go(.search) } label: {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                    Text("Search an issue or article…")
                    Spacer()
                }
                .font(.jakarta(15, relativeTo: .body))
                .foregroundStyle(Color.soiMuted)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .background(Color.soiCard, in: .capsule)
                .overlay(Capsule().strokeBorder(Color.soiLine))
            }
            .buttonStyle(.press)
            .accessibilityLabel("Search an issue or article")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private func rowHead(_ title: String, side: String) -> some View {
        HStack(alignment: .lastTextBaseline) {
            Text(title).font(.cita(21, relativeTo: .title2)).foregroundStyle(Color.soiInk).accessibilityAddTraits(.isHeader)
            Spacer()
            Text(side).font(.jakarta(12.5, .semibold, relativeTo: .caption)).foregroundStyle(Color.soiMuted)
        }
        .padding(EdgeInsets(top: 20, leading: 16, bottom: 10, trailing: 16))
    }

    private func jump(_ y: Int, proxy: ScrollViewProxy, animate: Bool = true) {
        jumping = true
        on = y
        withAnimation(animate && !reduceMotion ? .soiSmooth : nil) { proxy.scrollTo(y, anchor: .top) }
        Task { try? await Task.sleep(for: .milliseconds(650)); jumping = false }
    }
}

/// The years, newest first; the one on screen is filled.
private struct YearChips: View {
    let years: [Int]
    let on: Int?
    let tap: (Int) -> Void

    var body: some View {
        ScrollViewReader { p in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(years, id: \.self) { y in
                        Button { tap(y) } label: {
                            Text(String(y))
                                .font(.jakarta(13.5, .bold, relativeTo: .subheadline))
                                .foregroundStyle(on == y ? Color.white : Color.soiAccent)
                                .padding(.horizontal, 16)
                                .frame(minHeight: 38)
                                .background(on == y ? Color.soiTealDark : Color.soiAccent.opacity(0.12), in: .capsule)
                        }
                        .buttonStyle(.press)
                        .accessibilityAddTraits(on == y ? .isSelected : [])
                        .id(y)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
            }
            .scrollIndicators(.hidden)
            .background(Color.soiBackground.opacity(0.97))
            .onChange(of: on) { _, y in
                guard let y else { return }
                withAnimation(.soiSmooth) { p.scrollTo(y, anchor: .center) }
            }
            .sensoryFeedback(.selection, trigger: on)
        }
    }
}

/// The newest issue as a wide photo card.
private struct Featured: View {
    let issue: IssueInfo
    let photo: String
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.go(.issue(slug: issue.slug)) } label: {
            ZStack(alignment: .bottomLeading) {
                Photo(photo, maxPixel: 1100)
                Veil()
                VStack(alignment: .leading, spacing: 3) {
                    if let n = issue.number { Text("ISSUE \(n)").kicker() }
                    Text(issue.period).font(.cita(22, relativeTo: .title2)).foregroundStyle(.white)
                    Text("\(issue.articleCount) articles" + (issue.audioCount > 0 ? " · \(issue.audioCount) to listen" : ""))
                        .font(.jakarta(12.5, relativeTo: .caption)).foregroundStyle(.white.opacity(0.85))
                }
                .padding(18)
            }
            .frame(height: 200)
            .clipShape(.rect(cornerRadius: 24))
        }
        .buttonStyle(.press)
        .accessibilityLabel("Issue \(issue.number.map { String($0) } ?? ""), \(issue.period)")
    }
}

/// One issue in a year's row: the cover with its number, how much has been read, and the months.
struct ArchiveCover: View {
    let issue: IssueInfo
    let readFrac: Double
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.go(.issue(slug: issue.slug)) } label: {
            VStack(alignment: .leading, spacing: 8) {
                Cover(slug: issue.slug, period: issue.period, width: 124, radius: 8)
                    .overlay(alignment: .topLeading) {
                        if let n = issue.number {
                            Text(String(n))
                                .font(.jakarta(11, .bold, relativeTo: .caption2))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .frame(minWidth: 22, minHeight: 22)
                                .background(Color.soiTealDark.opacity(0.85), in: .capsule)
                                .padding(6)
                        }
                    }
                    .overlay(alignment: .bottomLeading) {
                        if readFrac > 0 { Rectangle().fill(Color.soiGold).frame(width: 124 * readFrac, height: 3) }
                    }
                    .clipShape(.rect(cornerRadius: 8))
                Text(issue.months)
                    .font(.jakarta(13, .semibold, relativeTo: .footnote))
                    .foregroundStyle(Color.soiInk)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(width: 124, alignment: .leading)
            }
        }
        .buttonStyle(.press)
        .accessibilityLabel("Issue \(issue.number.map { String($0) } ?? ""), \(issue.period)" + (readFrac > 0 ? ", \(Int(readFrac * 100)) percent read" : ""))
    }
}
