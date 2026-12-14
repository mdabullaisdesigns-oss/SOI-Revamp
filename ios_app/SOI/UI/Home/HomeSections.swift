import SwiftUI

/// The row of shortcut circles under the sky.
struct QuickCircles: View {
    @Environment(Router.self) private var router

    private struct Item: Identifiable {
        let label: String
        let symbol: String
        let action: @MainActor (Router) -> Void
        var id: String { label }
    }

    private let items: [Item] = [
        Item(label: "Archive", symbol: "books.vertical") { $0.show(.archive) },
        Item(label: "Quotes", symbol: "quote.opening") { $0.go(.quotes()) },
        Item(label: "Saved", symbol: "bookmark") { $0.show(.saved) },
        Item(label: "Gems", symbol: "diamond") { $0.go(.gems) },
        Item(label: "Topics", symbol: "square.grid.2x2") { $0.go(.topics()) },
        Item(label: "Search", symbol: "magnifyingglass") { $0.go(.search) },
        Item(label: "About", symbol: "info.circle") { $0.go(.about()) },
        Item(label: "Contact", symbol: "envelope") { $0.go(.contact()) },
    ]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 14) {
                ForEach(items) { it in
                    Button { it.action(router) } label: {
                        VStack(spacing: 7) {
                            Image(systemName: it.symbol)
                                .font(.system(size: 22, weight: .regular))
                                .foregroundStyle(Color.soiAccent)
                                .frame(width: 58, height: 58)
                                .background(Color.soiCard, in: .circle)
                                .overlay(Circle().strokeBorder(Color.soiLine))
                                .shadow(color: Color.soiTealDark.opacity(0.18), radius: 8, y: 6)
                            Text(it.label)
                                .font(.jakarta(12, .semibold, relativeTo: .caption))
                                .foregroundStyle(Color.soiInk)
                                .lineLimit(1)
                        }
                        .frame(width: 66)
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel(it.label)
                }
            }
            .padding(.vertical, 6)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .scrollClipDisabled()
        .padding(.top, 16)
    }
}

/// "Explore by topic": twelve photo cards, each opens its topic.
struct TopicTrail: View {
    @Environment(Router.self) private var router

    var body: some View {
        VStack(spacing: 0) {
            SectionHeader("Explore by topic", link: "All topics") { router.go(.topics()) }
            Bleed(items: Indexed.list(soiTopics)) { t in
                Button { router.go(.topics(t.value.name)) } label: {
                    Photo(natureAsset(t.value.photo, small: true), maxPixel: 400)
                        .overlay(Veil(from: 0.4, opacity: 0.8))
                        .overlay(alignment: .bottomLeading) {
                            Text(t.value.name)
                                .font(.cita(16, relativeTo: .headline))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                                .padding(12)
                        }
                        .frame(width: 128, height: 170)
                        .clipShape(.rect(cornerRadius: 20))
                }
                .buttonStyle(.press)
                .accessibilityLabel(t.value.name)
            }
        }
    }
}

/// "Continue where you left": the last article read or listened to, with how far you got.
struct ContinueCard: View {
    let progress: Progress
    @Environment(Router.self) private var router
    @Environment(ContentStore.self) private var content

    var body: some View {
        let p = progress
        let left = p.min > 0 ? max(1, Int((Double(p.min) * (1 - p.frac)).rounded())) : 0
        let line = ([p.label] + (left > 0 ? ["\(left) min left"] : []) + (p.t > 0 ? ["paused at \(mmss(p.t))"] : [])).joined(separator: " · ")
        Button { router.go(.issue(slug: p.slug, article: p.id, at: p.t)) } label: {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    Cover(slug: p.slug, period: content.issue(p.slug)?.period ?? "", width: 64, radius: 8)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Continue where you left").kicker(11, color: .soiGold, spacing: 0.12)
                        Text(p.title)
                            .font(.cita(19, bold: true, relativeTo: .title3))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .padding(.top, 6)
                        Text(line)
                            .font(.jakarta(12, relativeTo: .caption))
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(2)
                            .padding(.top, 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
                    Image(systemName: "play.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.soiTealDark)
                        .frame(width: 44, height: 44)
                        .background(Color.soiGold, in: .circle)
                }
                ProgressLine(value: p.frac, height: 4, track: .white.opacity(0.2), fill: .soiGold)
            }
            .padding(18)
            .background(Color.soiTeal, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Continue \(p.title). \(line)")
        .accessibilityAddTraits(.isButton)
        .padding(.horizontal, 14)
        .padding(.top, 12)
    }
}

/// "Latest issue": the photo card, your progress in it, its articles and the year's other issues.
struct LatestIssue: View {
    let issue: IssueInfo
    let photos: PhotoPicker
    @Environment(Router.self) private var router
    @Environment(Store.self) private var store
    @Environment(ContentStore.self) private var content

    var body: some View {
        let i = issue
        let readN = store.readCount(i.slug)
        let p = store.progress
        let here = p?.slug == i.slug
        let mins = i.minutes
        let hero = photos.path("issue\(i.slug)")
        let artPhotos = i.arts.enumerated().map { photos.path("art\($0.element.id)\($0.offset)", small: true) }
        let same = Array(content.issues.filter { $0.year == i.year && $0.slug != i.slug }.reversed())
        let offline = store.offlineIssues.contains(i.slug)

        VStack(spacing: 0) {
            SectionHeader("Latest issue", link: "All issues") { router.show(.archive) }
            // the photo card
            Button { router.go(.issue(slug: i.slug)) } label: {
                Photo(hero, maxPixel: 1200)
                    .overlay(Veil(from: 0.35, opacity: 0.82))
                    .overlay(alignment: .topLeading) {
                        Cover(slug: i.slug, period: i.period, width: 66, radius: 4, shadow: false)
                            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.white, lineWidth: 2).padding(-1))
                            .shadow(color: .black.opacity(0.4), radius: 9, y: 8)
                            .padding(18)
                    }
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(i.number.map { "New · Issue \($0)" } ?? "New").kicker(10.5, color: .soiGold, spacing: 0.14)
                            Text(i.period).font(.cita(23, relativeTo: .title2)).foregroundStyle(.white)
                            Text("\(i.articleCount) articles · \(mins > 0 ? "\(mins) min to read" : "read & listen")")
                                .font(.jakarta(12.5, relativeTo: .footnote))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        .padding(.leading, 18).padding(.bottom, 16).padding(.trailing, 76)
                    }
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 19))
                            .foregroundStyle(Color.soiTealDark)
                            .frame(width: 52, height: 52)
                            .background(Color.soiGold, in: .circle)
                            .padding(.trailing, 14).padding(.bottom, 16)
                    }
                    .frame(height: 230)
                    .clipShape(.rect(cornerRadius: 26))
            }
            .buttonStyle(.press(0.985))
            .accessibilityLabel("Open \(i.period). \(i.articleCount) articles")
            .overlay(alignment: .topTrailing) {
                Button {
                    if offline { router.say("Already on this phone") } else { router.go(.issue(slug: i.slug, tab: "audio")) }
                } label: {
                    Image(systemName: offline ? "checkmark.circle.fill" : "arrow.down.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.soiTeal)
                        .frame(width: 42, height: 42)
                        .background(.white, in: .circle)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.press)
                .accessibilityLabel(offline ? "Saved on this phone" : "Save the recordings on this phone")
                .padding(11)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)

            // your progress in it
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    ProgressLine(value: Double(readN) / Double(max(i.articleCount, 1)), height: 6, track: .soiTrack, fill: .soiAccent)
                    Text("\(readN) of \(i.articleCount) read")
                        .font(.jakarta(12.5, .semibold, relativeTo: .footnote))
                        .foregroundStyle(Color.soiMuted)
                }
                HStack(spacing: 12) {
                    PillButton(label: readN > 0 || here ? "Continue reading" : "Read & Listen") {
                        router.go(.issue(slug: i.slug, article: here ? p?.id : nil, at: here ? p?.t : nil))
                    }
                    if !i.pdf.isEmpty {
                        PillButton(label: "PDF", outline: true) { router.go(.pdf(url: i.pdf, title: shortPeriod(i.period))) }
                            .accessibilityLabel("PDF of the magazine")
                    }
                }
            }
            .padding(14)
            .background(Color.soiCard, in: .rect(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.soiLine))
            .padding(.horizontal, 14)
            .padding(.top, 10)

            // its articles
            SectionHeader("New in Issue \(i.number.map(String.init) ?? "")", link: "Open issue") { router.go(.issue(slug: i.slug)) }
            Bleed(items: Indexed.list(i.arts)) { item in
                let a = item.value
                Button { router.go(.issue(slug: i.slug, article: a.id)) } label: {
                    Photo(artPhotos[item.id], maxPixel: 640)
                        .overlay(Veil(from: 0.35, opacity: 0.85))
                        .overlay(alignment: .bottomLeading) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(a.kicker.isEmpty ? "Article" : a.kicker).kicker(9.5, color: .soiGold, spacing: 0.1).lineLimit(2)
                                Text(a.title)
                                    .font(.cita(20, relativeTo: .title3))
                                    .foregroundStyle(.white)
                                    .lineLimit(4)
                                Text("\(a.hasAudio ? "Listen" : "Read") · \(a.minutes) min")
                                    .font(.jakarta(12, relativeTo: .caption))
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            .multilineTextAlignment(.leading)
                            .padding(16)
                        }
                        .frame(width: 200, height: 270)
                        .clipShape(.rect(cornerRadius: 24))
                }
                .buttonStyle(.press)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(a.title). \(a.hasAudio ? "Listen" : "Read"), \(a.minutes) minutes")
                .accessibilityAddTraits(.isButton)
            }

            // the year's other issues
            if !same.isEmpty {
                SectionHeader("Earlier in \(String(i.year))", link: "All issues") { router.show(.archive) }
                Bleed(items: same) { x in
                    Button { router.go(.issue(slug: x.slug)) } label: {
                        // the cover zoomed in on its picture, as on the website
                        Photo(x.cover, maxPixel: 700, zoom: 2.15 * 150 / (120 * 1.414), anchor: UnitPoint(x: 0.5, y: 0.64))
                            .overlay(Veil(from: 0.45, opacity: 0.8))
                            .overlay(alignment: .bottomLeading) {
                                Text(x.months).font(.cita(15, relativeTo: .subheadline)).foregroundStyle(.white).padding(10)
                            }
                            .frame(width: 120, height: 150)
                            .clipShape(.rect(cornerRadius: 18))
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel(x.period)
                }
            }
        }
    }
}

/// "Your day with SOI": quote, listen and quiz on a dashed path; done steps get a green tick.
struct DayPath: View {
    let issue: IssueInfo
    @Environment(Router.self) private var router
    @Environment(Store.self) private var store

    private struct Step: Identifiable {
        let state: String
        let small: String
        let title: String
        let note: String
        let route: Route
        var id: String { small }
    }

    var body: some View {
        let dk = Store.dayKey()
        let p = store.progress
        let a0 = issue.arts.first
        let steps = [
            Step(state: store.quoteDay == dk ? "done" : "", small: "Quote of the day", title: "Reflect on one thought", note: "1 min", route: .quotes()),
            Step(state: store.readToday ? "done" : (p != nil ? "now" : ""), small: "Listen",
                 title: p?.title ?? a0?.title ?? "The first article",
                 note: p != nil ? "Continue listening" : "\(a0?.minutes ?? 3) min · listen or read",
                 route: p.map { Route.issue(slug: $0.slug, article: $0.id, at: $0.t) } ?? Route.issue(slug: issue.slug, article: a0?.id)),
            Step(state: store.quizDay == dk ? "done" : "", small: "Quiz", title: "Ten questions on this issue", note: "+ gems",
                 route: .issue(slug: issue.slug, tab: "quiz")),
        ]
        VStack(spacing: 0) {
            SectionHeader("Your day with SOI")
            VStack(spacing: 12) {
                ForEach(steps) { s in step(s) }
            }
            .background(alignment: .leading) {
                DashedLine().frame(width: 2.5).padding(.vertical, 18).padding(.leading, 11)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
        }
    }

    private func step(_ s: Step) -> some View {
        let done = s.state == "done", now = s.state == "now"
        return Button { router.go(s.route) } label: {
            HStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(done ? Color.soiGreen : now ? Color.soiCrimson : Color(light: 0xF7F6F0, dark: 0x1D3A46))
                        .overlay(Circle().strokeBorder(done ? Color.soiGreen : now ? Color(hex: 0xF6B3BE) : Color(hex: 0xA9A595), lineWidth: 2.5))
                        .background(Circle().fill(Color.soiCrimson.opacity(now ? 0.25 : 0)).padding(-4))
                    if done {
                        Image(systemName: "checkmark").font(.system(size: 11, weight: .heavy)).foregroundStyle(.white)
                    }
                }
                .frame(width: 24, height: 24)
                .frame(width: 34, alignment: .leading)
                VStack(alignment: .leading, spacing: 3) {
                    Text(s.small).kicker(10, color: .soiKicker, spacing: 0.12)
                    Text(s.title)
                        .font(.cita(17, relativeTo: .headline))
                        .foregroundStyle(Color.soiInk)
                        .lineLimit(2)
                    Text(s.note).font(.jakarta(12, relativeTo: .caption)).foregroundStyle(Color.soiMuted)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(EdgeInsets(top: 13, leading: 15, bottom: 13, trailing: 15))
                .background(Color.soiCard, in: .rect(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.soiLine))
                .background(RoundedRectangle(cornerRadius: 18).fill(Color.soiLine).offset(y: 3))
            }
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(s.small): \(s.title)\(done ? ", done" : "")")
        .accessibilityAddTraits(.isButton)
    }
}

private struct DashedLine: View {
    var body: some View {
        GeometryReader { g in
            Path { p in
                p.move(to: CGPoint(x: g.size.width / 2, y: 0))
                p.addLine(to: CGPoint(x: g.size.width / 2, y: g.size.height))
            }
            .stroke(Color(light: 0xCFCBBB, dark: 0x2B4B57), style: StrokeStyle(lineWidth: 2.5, dash: [5, 5]))
        }
        .accessibilityHidden(true)
    }
}

/// "How to use SOI": the four short guide videos.
struct GuideRow: View {
    @Environment(Router.self) private var router
    @Environment(Store.self) private var store

    static let guides: [(name: String, title: String, length: String)] = [
        ("guide-1-read-along", "Listen with read-along", "0:40"),
        ("guide-2-offline", "Save issues for offline", "0:36"),
        ("guide-3-quizzes", "Earn gems with quizzes", "0:30"),
        ("guide-4-share", "Share an article", "0:27"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            SectionHeader("How to use SOI", link: "Welcome tour") { router.go(.welcome) }
            Bleed(items: Indexed.list(Self.guides)) { item in
                let g = item.value
                let watched = store.videosWatched.contains(g.name)
                Button { router.go(.video(g.name)) } label: {
                    GuideThumb(name: g.name)
                        .overlay(Veil(from: 0.62, opacity: 0.55, color: Color(hex: 0x0E2530)))
                        .overlay(alignment: .topLeading) {
                            Text("\(item.id + 1) of 4 · \(g.length)")
                                .font(.jakarta(10.5, .bold, relativeTo: .caption2))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Color(hex: 0x0E2530, opacity: 0.7), in: .capsule)
                                .padding(10)
                        }
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.soiTeal)
                                .frame(width: 30, height: 30)
                                .background(Color.soiGold, in: .circle)
                                .padding(10)
                        }
                        .overlay(alignment: .bottomLeading) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(g.title).font(.cita(16, relativeTo: .headline)).foregroundStyle(.white)
                                if watched {
                                    Text("Watched ✓").font(.jakarta(11, .semibold, relativeTo: .caption2)).foregroundStyle(Color.soiGold)
                                }
                            }
                            .multilineTextAlignment(.leading)
                            .padding(.horizontal, 12).padding(.bottom, 14)
                        }
                        .frame(width: 148, height: 236)
                        .clipShape(.rect(cornerRadius: 18))
                }
                .buttonStyle(.press)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(g.title), video \(item.id + 1) of 4\(watched ? ", watched" : "")")
                .accessibilityAddTraits(.isButton)
            }
        }
    }
}
