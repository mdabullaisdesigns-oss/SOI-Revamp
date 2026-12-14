import SwiftUI
import TipKit

enum IssueTab: String, Hashable {
    case read, audio
}

/// The issue page: a full-width photo, the sheet with the issue's name and number, the other issues of
/// that year, the tabs (Read & Listen · Audio only · Quiz · PDF) and the articles, each opening in place.
struct IssueView: View {
    let slug: String
    var article: String?
    var at: Double?
    var tab: String?

    @Environment(ContentStore.self) private var content
    @Environment(Store.self) private var store
    @Environment(AudioEngine.self) private var engine
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    @State private var issue: IssueData?
    @State private var failed = false
    @State private var selected: IssueTab = .read
    @State private var open: String?
    @State private var solid = false
    @State private var lastTouch = Date.distantPast
    @State private var followed = -1
    @State private var photos = PhotoPicker()
    @State private var arrived = false

    private let heroHeight: CGFloat = 470
    private let sheetTop: CGFloat = 442

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ZStack(alignment: .top) {
                    hero
                    VStack(spacing: 0) {
                        Color.clear.frame(height: sheetTop)
                        if let issue {
                            sheet(issue)
                            list(issue, proxy: proxy)
                        } else {
                            loadingSheet
                        }
                    }
                }
                .padding(.bottom, 40)
            }
            .ignoresSafeArea(edges: .top)
            .background(Color.soiBackground)
            .onScrollGeometryChange(for: Bool.self) { g in
                g.contentOffset.y + g.contentInsets.top > heroHeight - 120
            } action: { _, on in
                withAnimation(.easeOut(duration: 0.2)) { solid = on }
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting || phase == .decelerating { lastTouch = .now }
            }
            .onChange(of: engine.sentence) { _, s in follow(s, proxy: proxy) }
            .task {
                if issue == nil { issue = await IssueLoader.shared.load(slug); failed = issue == nil }
                arrive(proxy: proxy)
            }
        }
        .navigationTitle(solid ? shortPeriod(issue?.period ?? "") : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(solid ? .automatic : .hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let issue {
                    ShareLink(item: URL(string: "\(SOIConfig.site)/issues/\(issue.slug)/")!,
                              subject: Text(issue.number.map { "Spirit of Islam, Issue \($0)" } ?? "Spirit of Islam"),
                              message: Text("\(issue.number.map { "Spirit of Islam, Issue \($0)" } ?? "Spirit of Islam") · \(issue.period)")) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share this issue")
                }
            }
        }
    }

    // MARK: the photo

    private var hero: some View {
        Photo(photos.path("issue\(slug)"), maxPixel: 1300)
            .frame(height: heroHeight)
            .frame(maxWidth: .infinity)
            .visualEffect { c, proxy in
                let y = proxy.frame(in: .scrollView(axis: .vertical)).minY
                // pulled down: the photo stays at the top; scrolled up: it drifts at 40% of the speed
                return c.offset(y: y > 0 ? -y : -y * 0.4)
            }
            .overlay(alignment: .top) {
                LinearGradient(colors: [.black.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 140)
                    .allowsHitTesting(false)
            }
            .accessibilityHidden(true)
    }

    private var loadingSheet: some View {
        VStack {
            if failed {
                Text("This issue could not be opened.").font(.jakarta(15)).foregroundStyle(Color.soiMuted)
            } else {
                ProgressView().tint(Color.soiAccent)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 400)
        .background(Color.soiBackground, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
    }

    // MARK: the sheet

    private func sheet(_ issue: IssueData) -> some View {
        let audio = issue.withAudio.count
        return VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color.soiLine).frame(width: 40, height: 4).frame(maxWidth: .infinity).padding(.top, 11)
            IssueHead(issue: issue, audio: audio).padding(.horizontal, 18).padding(.top, 18)
            YearStrip(issue: issue).padding(.top, 18)
            tabs(issue).padding(.top, 18).padding(.bottom, 16)
        }
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
        .background(Color.soiBackground, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
    }

    private func tabs(_ issue: IssueData) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                tabButton("Read & Listen", icon: "book", on: selected == .read) { select(.read) }
                if !issue.withAudio.isEmpty {
                    tabButton("Audio only", icon: "headphones", on: selected == .audio) { select(.audio) }
                }
                if !issue.quiz.isEmpty {
                    tabButton("Quiz", icon: "questionmark.bubble", on: false) { router.go(.quiz(slug)) }
                }
                if !issue.pdf.isEmpty {
                    tabButton("PDF", icon: "doc.richtext", on: false) { router.go(.pdf(url: issue.pdf, title: shortPeriod(issue.period))) }
                }
            }
            .padding(.horizontal, 18)
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func tabButton(_ label: String, icon: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(label, systemImage: icon)
                .font(.jakarta(14, .bold, relativeTo: .subheadline))
                .foregroundStyle(on ? Color.soiOnAccent : Color.soiAccent)
                .padding(.horizontal, 16)
                .frame(minHeight: 40)
                .background(on ? Color.soiAccent : Color.soiAccent.opacity(0.1), in: .capsule)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func select(_ t: IssueTab) {
        withAnimation(.soiSnappy) { selected = t }
    }

    // MARK: the articles

    @ViewBuilder
    private func list(_ issue: IssueData, proxy: ScrollViewProxy) -> some View {
        VStack(spacing: 10) {
            if selected == .audio {
                TipView(ListenTip()).tipBackground(Color.soiCard)
                DownloadAllCard(issue: issue)
                ForEach(issue.withAudio) { a in
                    AudioRow(issue: issue, article: a) {
                        if !engine.isCurrent(issue.slug, a.id) { engine.play(issue, a) }
                        engine.playerOpen = true
                    }
                }
            } else {
                ForEach(issue.articles) { a in
                    ArticleCard(
                        issue: issue, article: a, open: open == a.id,
                        lit: open == a.id && store.readAlong && engine.isCurrent(issue.slug, a.id) ? engine.sentence : -1,
                        tappable: engine.isCurrent(issue.slug, a.id) && a.hasAudio && !voiceOver,
                        onToggle: { toggle(a.id, proxy: proxy) },
                        onNext: a.index + 1 < issue.articles.count ? { next(issue, a, proxy: proxy) } : nil,
                        onAll: { toList(proxy: proxy) },
                        onSentence: { s in engine.seek(sentence: s, in: issue, a) }
                    )
                    .background(alignment: .top) {
                        Color.clear.frame(height: 1).offset(y: -112).id("card-\(a.id)")
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
        .id("articles")
        .background(alignment: .top) { Color.clear.frame(height: 1).offset(y: -230).id("list-top") }
    }

    private func toggle(_ id: String, proxy: ScrollViewProxy) {
        if open == id {
            withAnimation(reduceMotion ? .none : .soiSmooth) { open = nil }
            return
        }
        withAnimation(reduceMotion ? .none : .soiSmooth) { open = id }
        Task {
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(reduceMotion ? .none : .soiSmooth) { proxy.scrollTo("card-\(id)", anchor: .top) }
        }
    }

    private func next(_ issue: IssueData, _ a: Article, proxy: ScrollViewProxy) {
        let n = issue.articles[a.index + 1]
        if engine.playing && engine.track?.slug == issue.slug && n.hasAudio { engine.play(issue, n) }
        toggle(n.id, proxy: proxy)
    }

    private func toList(proxy: ScrollViewProxy) {
        withAnimation(reduceMotion ? .none : .soiSmooth) {
            open = nil
            proxy.scrollTo("list-top", anchor: .top)
        }
    }

    /// on arrival: open the asked-for article, start Continue where it was left, or the audio tab
    private func arrive(proxy: ScrollViewProxy) {
        guard !arrived, let issue else { return }
        arrived = true
        if tab == "audio", !issue.withAudio.isEmpty { selected = .audio }
        guard let id = article, let a = issue.article(id) else { return }
        open = id
        if let at, a.hasAudio, !engine.isCurrent(issue.slug, a.id), !engine.playing {
            engine.play(issue, a, at: at)
        }
        Task {
            try? await Task.sleep(for: .milliseconds(120))
            let s = engine.isCurrent(issue.slug, a.id) ? engine.sentence : -1
            if s >= 0, let b = Reader.block(of: s, in: a) {
                followed = b
                proxy.scrollTo(Reader.anchor(a.id, b), anchor: UnitPoint(x: 0.5, y: 0.35))
            } else {
                proxy.scrollTo("card-\(id)", anchor: .top)
            }
        }
    }

    /// Read along: the page follows the voice, unless the reader has just scrolled by hand.
    private func follow(_ s: Int, proxy: ScrollViewProxy) {
        guard s >= 0, store.readAlong, selected == .read, let t = engine.track, t.slug == slug, open == t.id,
              let a = issue?.article(t.id), let b = Reader.block(of: s, in: a), b != followed,
              Date.now.timeIntervalSince(lastTouch) > 3 else { return }
        followed = b
        withAnimation(reduceMotion ? .none : .easeInOut(duration: 0.6)) {
            proxy.scrollTo(Reader.anchor(a.id, b), anchor: UnitPoint(x: 0.5, y: 0.3))
        }
    }
}

// MARK: - the head of the sheet

private struct IssueHead: View {
    let issue: IssueData
    let audio: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image("Pigeon").renderingMode(.template).resizable().scaledToFit().frame(width: 19, height: 18)
                    .foregroundStyle(Color.soiAccent.opacity(0.75))
                Text("Spirit of Islam" + (issue.year.isEmpty ? "" : " · \(issue.year)"))
                    .font(.jakarta(13, .medium, relativeTo: .footnote)).foregroundStyle(Color.soiMuted)
            }
            .accessibilityElement(children: .combine)
            // at the largest text sizes the issue number goes under the title, so the title keeps the width
            let row = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            row {
                Text(issue.period)
                    .font(.cita(30, relativeTo: .largeTitle))
                    .foregroundStyle(Color.soiInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                if let n = issue.number {
                    VStack(spacing: 4) {
                        Text("\(n)").font(.cita(24, relativeTo: .title2)).foregroundStyle(Color.soiCrimson)
                        Text("ISSUE").font(.jakarta(10, .heavy, relativeTo: .caption2)).tracking(1.4).foregroundStyle(Color.soiInk)
                    }
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .frame(minWidth: 58, minHeight: 55)
                    .background(Color.soiAccent.opacity(0.1), in: .rect(cornerRadius: 16))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Issue \(n)")
                }
            }
            Text("\(issue.articles.count) articles" + (audio > 0 ? " · \(audio) to listen" : ""))
                .font(.jakarta(13.5, .medium, relativeTo: .subheadline))
                .foregroundStyle(Color.soiMuted)
        }
    }
}

/// The other issues of the same year, newest first, then "All issues".
private struct YearStrip: View {
    let issue: IssueData
    @Environment(ContentStore.self) private var content
    @Environment(Router.self) private var router

    var body: some View {
        let info = content.issue(issue.slug)
        let same = content.issues.filter { $0.year == info?.year }
        let shown = Array(same.suffix(6).reversed())
        if !shown.isEmpty {
            ScrollViewReader { p in
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(shown) { x in
                            chip(on: x.slug == issue.slug, cover: x.slug, big: shortPeriod(x.months), small: x.number.map { "No. \($0)" } ?? "", label: x.period) {
                                router.replaceTop(.issue(slug: x.slug))
                            }
                            .id(x.slug)
                        }
                        chip(on: false, cover: nil, big: "All", small: "issues", label: "All issues") { router.show(.archive) }
                    }
                    .padding(.horizontal, 18)
                }
                .scrollIndicators(.hidden)
                .onAppear { p.scrollTo(issue.slug, anchor: .center) }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
    }

    private func chip(on: Bool, cover: String?, big: String, small: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Group {
                    if let cover {
                        Cover(slug: cover, width: 28, radius: 4, shadow: false)
                    } else {
                        Image(systemName: "books.vertical").font(.system(size: 14)).foregroundStyle(Color.soiAccent)
                            .frame(width: 28, height: 40)
                            .background(Color.soiAccent.opacity(0.08), in: .rect(cornerRadius: 4))
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(big).font(.jakarta(13, .bold, relativeTo: .footnote)).foregroundStyle(on ? Color.white : Color.soiInk)
                    Text(small).font(.jakarta(11.5, .semibold, relativeTo: .caption)).foregroundStyle(on ? Color.soiGold : Color.soiMuted)
                }
            }
            .padding(EdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 16))
            .background(on ? Color.soiTeal : Color.soiCard, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(on ? Color.clear : Color.soiLine))
        }
        .buttonStyle(.press)
        .disabled(on)
        .accessibilityLabel(label)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
