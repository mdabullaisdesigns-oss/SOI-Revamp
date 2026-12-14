import SwiftUI
import SwiftData

/// One article of an issue: its number, kicker and title, how far you got, and when opened the listen card,
/// the text and the box at the end.
struct ArticleCard: View {
    let issue: IssueData
    let article: Article
    let open: Bool
    let lit: Int
    let tappable: Bool
    let onToggle: () -> Void
    let onNext: (() -> Void)?
    let onAll: () -> Void
    let onSentence: (Int) -> Void

    @Environment(Store.self) private var store
    @Environment(AudioEngine.self) private var engine

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onToggle) { head }
                .buttonStyle(.press)
                .accessibilityHint(open ? "Closes the article" : "Opens the article")
            if open {
                VStack(alignment: .leading, spacing: 18) {
                    byline
                    if article.hasAudio { ListenCard(issue: issue, article: article) }
                    Reader(article: article, lit: lit, tappable: tappable, onSentence: onSentence)
                        .environment(\.readerScale, store.readerSize)
                    EndBox(issue: issue, article: article, onNext: onNext, onAll: onAll)
                        .onAppear { store.markRead(issue.slug, article.id) }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 22)
                .transition(.opacity)
            }
        }
        .background(Color.soiCard, in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.soiLine.opacity(open ? 0 : 1)))
        .shadow(color: .black.opacity(open ? 0.08 : 0), radius: 18, y: 8)
    }

    private var head: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(article.num)
                .font(.cita(30, relativeTo: .title))
                .foregroundStyle(Color(red: 0xC9 / 255, green: 0xC2 / 255, blue: 0xA0 / 255))
                .frame(minWidth: 34, alignment: .leading)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                if !article.kicker.isEmpty {
                    Text(article.kicker.uppercased())
                        .font(.jakarta(11, .heavy, relativeTo: .caption2)).tracking(1.1)
                        .foregroundStyle(Color.soiOlive)
                }
                Text(article.title)
                    .font(.cita(17.5, bold: true, relativeTo: .headline))
                    .foregroundStyle(Color.soiInk)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                ArticleLine(slug: issue.slug, article: article)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.down")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.soiMuted)
                .rotationEffect(.degrees(open ? 180 : 0))
                .padding(.top, 6)
                .accessibilityHidden(true)
        }
        .padding(18)
        .contentShape(.rect)
    }

    private var byline: some View {
        let parts = [article.author, article.readMin].filter { !$0.isEmpty }
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(parts.joined(separator: " · "))
                .font(.jakarta(13, .medium, relativeTo: .footnote))
                .foregroundStyle(Color.soiMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
            SaveArticleButton(issue: issue, article: article)
        }
    }
}

/// "Save" under an article's title: keeps it on the Saved tab.
struct SaveArticleButton: View {
    let issue: IssueData
    let article: Article
    @Environment(\.modelContext) private var context
    @Environment(Router.self) private var router
    @Query private var match: [SavedArticle]

    init(issue: IssueData, article: Article) {
        self.issue = issue
        self.article = article
        let slug = issue.slug, id = article.id
        _match = Query(filter: #Predicate<SavedArticle> { $0.slug == slug && $0.article == id })
    }

    var body: some View {
        let saved = !match.isEmpty
        Button {
            if saved {
                for m in match { context.delete(m) }
                router.say("Removed from Saved")
            } else {
                context.insert(SavedArticle(issue, article))
                router.say("Saved. Find it on the Saved tab")
            }
            try? context.save()
        } label: {
            Label(saved ? "Saved" : "Save", systemImage: saved ? "bookmark.fill" : "bookmark")
                .font(.jakarta(13, .bold, relativeTo: .footnote))
                .foregroundStyle(Color.soiAccent)
                .contentTransition(.symbolEffect(.replace))
                .padding(.horizontal, 12).frame(minHeight: 32)
                .background(Color.soiTrack, in: .capsule)
        }
        .buttonStyle(.press)
        .accessibilityLabel(saved ? "Saved" : "Save this article")
        .accessibilityAddTraits(saved ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: saved)
    }
}

/// "🎧 6 min · 42%" with a thin gold bar, or "✓ Finished".
struct ArticleLine: View {
    let slug: String
    let article: Article
    @Environment(Store.self) private var store
    @Environment(AudioEngine.self) private var engine

    var body: some View {
        let f = engine.isCurrent(slug, article.id) ? max(engine.fraction, store.frac(slug, article.id)) : store.frac(slug, article.id)
        let done = f >= 0.97 || (store.isRead(slug, article.id) && f == 0 && !article.hasAudio)
        HStack(spacing: 8) {
            if done {
                Label("Finished", systemImage: "checkmark")
                    .font(.jakarta(12.5, .bold, relativeTo: .caption))
                    .foregroundStyle(Color.soiGreen)
            } else {
                if article.hasAudio {
                    Label("\(article.listenMin) min", systemImage: "headphones")
                } else {
                    Label(article.readMin, systemImage: "book")
                }
                if f > 0.01 {
                    Text("· \(Int((f * 100).rounded()))%")
                    Capsule().fill(Color.soiTrack).frame(width: 46, height: 4)
                        .overlay(alignment: .leading) {
                            Capsule().fill(Color.soiGold).frame(width: 46 * f, height: 4)
                        }
                        .accessibilityHidden(true)
                }
            }
        }
        .font(.jakarta(12.5, .semibold, relativeTo: .caption))
        .foregroundStyle(Color.soiMuted)
        .labelStyle(.titleAndIcon)
    }
}

/// The listen card at the top of an opened article: a wave that fills as it plays, the three buttons and
/// the chips Read along · Speed · Sleep · Autoplay.
struct ListenCard: View {
    let issue: IssueData
    let article: Article
    @Environment(Store.self) private var store
    @Environment(AudioEngine.self) private var engine
    @Environment(Router.self) private var router
    @State private var speed = false
    @State private var sleep = false

    private var current: Bool { engine.isCurrent(issue.slug, article.id) }

    var body: some View {
        let f = current ? engine.fraction : store.frac(issue.slug, article.id)
        VStack(spacing: 14) {
            Wave(fraction: f, seed: article.id.count)
                .frame(height: 34)
                .accessibilityHidden(true)
            HStack(spacing: 22) {
                round("gobackward.10", "Back 10 seconds", size: 44) { ensure(); engine.skip(-10) }
                Button { current ? engine.toggle() : engine.play(issue, article) } label: {
                    Image(systemName: current && engine.playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Color.soiTeal)
                        .frame(width: 64, height: 64)
                        .background(Color.soiGold, in: .circle)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.press)
                .accessibilityLabel(current && engine.playing ? "Pause" : "Listen to this article")
                .sensoryFeedback(.impact(weight: .light), trigger: engine.playing)
                round("goforward.10", "Forward 10 seconds", size: 44) { ensure(); engine.skip(10) }
            }
            Text(time)
                .font(.jakarta(13, .semibold, relativeTo: .footnote).monospacedDigit())
                .foregroundStyle(Color.white.opacity(0.8))
                .contentTransition(.numericText())
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    DownloadChip(issue: issue, article: article)
                    chip(store.readAlong ? "Read along: on" : "Read along: off", icon: "text.line.first.and.arrowtriangle.forward", on: store.readAlong) {
                        store.readAlong.toggle()
                        router.say(store.readAlong ? "The words light up as they are spoken" : "Read along is off")
                    }
                    chip("Speed \(rateLabel(store.rate))", icon: "speedometer", on: store.rate != 1) { speed = true }
                    chip(engine.sleep == .off ? "Sleep" : engine.sleep.short, icon: "moon", on: engine.sleep != .off) { sleep = true }
                    chip(store.autoplay ? "Autoplay: on" : "Autoplay: off", icon: "forward.end", on: store.autoplay) {
                        engine.setAutoplay(!store.autoplay)
                        router.say(store.autoplay ? "Autoplay on: the next article plays after 3 seconds" : "Autoplay off")
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -16)
        }
        .padding(16)
        .background(Color.soiTeal, in: .rect(cornerRadius: 20))
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $speed) { SpeedSheet() }
        .sheet(isPresented: $sleep) { SleepSheet() }
    }

    private var time: String {
        if current && engine.duration > 0 { return "\(clock(engine.position)) / \(clock(engine.duration))" }
        return "\(article.listenMin) min to listen"
    }

    private func ensure() { if !current { engine.play(issue, article, start: false) } }

    private func round(_ icon: String, _ label: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(.white.opacity(0.12), in: .circle)
        }
        .buttonStyle(.press)
        .accessibilityLabel(label)
    }

    private func chip(_ text: String, icon: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(text, systemImage: icon)
                .font(.jakarta(12.5, .bold, relativeTo: .caption))
                .foregroundStyle(on ? Color.soiTeal : .white)
                .padding(.horizontal, 12)
                .frame(minHeight: 34)
                .background(on ? Color.soiGold : .white.opacity(0.12), in: .capsule)
        }
        .buttonStyle(.press)
    }
}

/// "4:05"
func clock(_ s: Double) -> String {
    guard s.isFinite, s > 0 else { return "0:00" }
    let t = Int(s.rounded(.down))
    return t >= 3600 ? String(format: "%d:%02d:%02d", t / 3600, t / 60 % 60, t % 60) : String(format: "%d:%02d", t / 60, t % 60)
}

/// 32 bars of a still sound wave; the played part is gold.
struct Wave: View {
    let fraction: Double
    let seed: Int

    var body: some View {
        Canvas { ctx, size in
            let n = 32
            let gap: CGFloat = 3
            let w = (size.width - gap * CGFloat(n - 1)) / CGFloat(n)
            for k in 0..<n {
                let x = Double(k)
                let h = min(size.height, 7 + 24 * abs(sin(x * 1.3 + Double(seed)) * cos(x * 0.5)))
                let r = CGRect(x: CGFloat(k) * (w + gap), y: (size.height - h) / 2, width: w, height: h)
                let played = (Double(k) + 0.5) / Double(n) <= fraction
                ctx.fill(Path(roundedRect: r, cornerRadius: w / 2), with: .color(played ? Color.soiGold : Color.white.opacity(0.25)))
            }
        }
    }
}

/// The box at the end of an article: the next article, or the end of the issue, and three tiles.
struct EndBox: View {
    let issue: IssueData
    let article: Article
    let onNext: (() -> Void)?
    let onAll: () -> Void
    @Environment(Router.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("You reached the end of this article", systemImage: "checkmark.circle.fill")
                .font(.jakarta(14, .bold, relativeTo: .subheadline))
                .foregroundStyle(Color.soiGreen)
            if let onNext, article.index + 1 < issue.articles.count {
                let n = issue.articles[article.index + 1]
                Button(action: onNext) {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("NEXT ARTICLE · \(n.num)")
                                .font(.jakarta(11, .heavy, relativeTo: .caption2)).tracking(1.2)
                                .foregroundStyle(Color.soiGold)
                            Text(n.title)
                                .font(.cita(17, bold: true, relativeTo: .headline))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Color.soiTeal)
                            .frame(width: 42, height: 42)
                            .background(Color.soiGold, in: .circle)
                    }
                    .padding(16)
                    .background(Color.soiTeal, in: .rect(cornerRadius: 18))
                }
                .buttonStyle(.press)
                .accessibilityLabel("Next article: \(n.title)")
            } else {
                Text("That was the last article of this issue.")
                    .font(.jakarta(14.5, relativeTo: .body))
                    .foregroundStyle(Color.soiText)
            }
            HStack(spacing: 10) {
                if !issue.quiz.isEmpty { tile("Take the quiz", icon: "questionmark.bubble") { router.go(.quiz(issue.slug)) } }
                if !issue.pdf.isEmpty { tile("Read the PDF", icon: "doc.richtext") { router.go(.pdf(url: issue.pdf, title: shortPeriod(issue.period))) } }
                tile("All articles", icon: "list.bullet", action: onAll)
            }
        }
        .padding(16)
        .background(Color.soiAccent.opacity(0.06), in: .rect(cornerRadius: 20))
    }

    private func tile(_ text: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 18, weight: .semibold))
                Text(text).font(.jakarta(12.5, .bold, relativeTo: .caption)).multilineTextAlignment(.center)
            }
            .foregroundStyle(Color.soiAccent)
            .frame(maxWidth: .infinity, minHeight: 74)
            .background(Color.soiCard, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.soiLine))
        }
        .buttonStyle(.press)
    }
}

/// A row of the "Audio only" tab.
struct AudioRow: View {
    let issue: IssueData
    let article: Article
    let onOpen: () -> Void
    @Environment(AudioEngine.self) private var engine

    var body: some View {
        let on = engine.isPlaying(issue.slug, article.id)
        HStack(spacing: 14) {
            Button { engine.isCurrent(issue.slug, article.id) ? engine.toggle() : engine.play(issue, article) } label: {
                Image(systemName: on ? "pause.fill" : "play.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.soiTeal)
                    .frame(width: 46, height: 46)
                    .background(Color.soiGold, in: .circle)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.press)
            .accessibilityLabel(on ? "Pause \(article.title)" : "Play \(article.title)")
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(article.title)
                        .font(.cita(16.5, bold: true, relativeTo: .headline))
                        .foregroundStyle(Color.soiInk)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 8) {
                        ArticleLine(slug: issue.slug, article: article)
                        SavedMark(url: article.audio)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.press)
        }
        .padding(14)
        .background(Color.soiCard, in: .rect(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(on ? Color.soiGold : Color.soiLine))
    }
}
