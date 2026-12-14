import SwiftUI

/// The full player: the issue's articles as cards you can swipe between, or the words as they are spoken,
/// then the title, the seek bar, the controls, and Speed · Sleep · Article.
struct FullPlayer: View {
    @Environment(AudioEngine.self) private var engine
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var issue: IssueData?
    @State private var scrubbing: Double?
    @State private var speed = false
    @State private var sleep = false
    @State private var shown: String?
    @State private var photos = PhotoPicker()

    var body: some View {
        if let t = engine.track {
            GeometryReader { g in
                ScrollView {
                    VStack(spacing: 0) {
                        topRow(t)
                        Group {
                            if store.playerWords, let a = issue?.article(t.id), !a.starts.isEmpty {
                                Lyrics(article: a)
                                    .frame(height: min(340, g.size.height * 0.4))
                            } else {
                                carousel(t)
                                    .frame(height: min(330, g.size.height * 0.4))
                            }
                        }
                        .padding(.top, 10)
                        titles(t).padding(.top, 18)
                        readAlongCard.padding(.top, 16)
                        seekBar.padding(.top, 18)
                        controls.padding(.top, 10)
                        if let c = engine.countdown, let n = engine.nextTrack { countdown(c, n).padding(.top, 14) }
                        bottomCards(t).padding(.top, 18)
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 30)
                    .frame(maxWidth: 620)
                    .frame(maxWidth: .infinity, minHeight: g.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .background { backdrop(t) }
            .task(id: t.slug) { issue = await IssueLoader.shared.load(t.slug) }
            .sheet(isPresented: $speed) { SpeedSheet() }
            .sheet(isPresented: $sleep) { SleepSheet() }
            .sensoryFeedback(.selection, trigger: t.id)
        } else {
            Color.soiBackground.onAppear { dismiss() }
        }
    }

    // MARK: parts

    private func backdrop(_ t: Track) -> some View {
        ZStack(alignment: .top) {
            Color.soiBackground
            Photo(photos.path("issue\(t.slug)"), maxPixel: 1100)
                .frame(height: 380)
                .frame(maxWidth: .infinity)
                .clipped()
                .opacity(0.62)
                .mask(LinearGradient(colors: [.black, .black.opacity(0.6), .clear], startPoint: .top, endPoint: .bottom))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func topRow(_ t: Track) -> some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.down").font(.system(size: 17, weight: .bold)).frame(width: 44, height: 44)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Close the player")
            Spacer()
            Text(t.issueLong)
                .font(.jakarta(12.5, .bold, relativeTo: .caption))
                .foregroundStyle(Color.soiInk)
                .lineLimit(1)
            Spacer()
            ShareLink(item: URL(string: "\(SOIConfig.site)/issues/\(t.slug)/#\(t.id)")!,
                      message: Text("\(t.title) · Spirit of Islam")) {
                Image(systemName: "square.and.arrow.up").font(.system(size: 16, weight: .bold)).frame(width: 44, height: 44)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Share this article")
        }
        .tint(Color.soiInk)
        .padding(.top, 8)
    }

    /// the articles of the issue that have a recording, as cards; swipe to another to play it
    private func carousel(_ t: Track) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 14) {
                ForEach(engine.queue) { q in
                    PlayerCard(track: q, photo: photos.path("art\(q.id)", small: true), current: q.id == t.id)
                        .containerRelativeFrame(.horizontal) { w, _ in w * 0.62 }
                        .scrollTransition(.interactive) { c, phase in
                            c.rotation3DEffect(.degrees(reduceMotion ? 0 : phase.value * -28), axis: (0, 1, 0), perspective: 0.6)
                                .scaleEffect(phase.isIdentity ? 1 : 0.86)
                                .opacity(phase.isIdentity ? 1 : 0.6)
                        }
                        .id(q.id)
                        .onTapGesture { if q.id != t.id { engine.play(q) } }
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, 60, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .scrollPosition(id: $shown, anchor: .center)
        .padding(.horizontal, -22)
        .onAppear { shown = t.id }
        .onChange(of: t.id) { _, id in withAnimation(.soiSmooth) { shown = id } }
        .onScrollPhaseChange { _, phase in
            if phase == .idle, let s = shown, s != engine.track?.id, let q = engine.queue.first(where: { $0.id == s }) {
                engine.play(q)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Article \(t.articleIndex + 1): \(t.title)")
        .accessibilityAdjustableAction { d in
            switch d {
            case .increment: engine.next()
            case .decrement: engine.previous()
            @unknown default: break
            }
        }
    }

    private func titles(_ t: Track) -> some View {
        VStack(spacing: 6) {
            if !t.kicker.isEmpty {
                Text(t.kicker.uppercased()).font(.jakarta(11, .heavy, relativeTo: .caption2)).tracking(1.2).foregroundStyle(Color.soiOlive)
            }
            Text(t.title)
                .font(.cita(25, bold: true, relativeTo: .title))
                .foregroundStyle(Color.soiInk)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
            Text(([t.author].filter { !$0.isEmpty } + ["Article \(t.articleIndex + 1) of \(t.articleCount)"]).joined(separator: " · "))
                .font(.jakarta(13, .medium, relativeTo: .footnote))
                .foregroundStyle(Color.soiMuted)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var readAlongCard: some View {
        Button {
            withAnimation(.soiSmooth) { store.playerWords.toggle() }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "text.quote").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.soiAccent)
                Text("See the words as they are spoken")
                    .font(.jakarta(14, .semibold, relativeTo: .subheadline)).foregroundStyle(Color.soiInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Toggle("", isOn: .constant(store.playerWords)).labelsHidden().allowsHitTesting(false).tint(Color.soiAccent)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 54)
            .background(Color.soiCard, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.press)
        .accessibilityLabel("See the words as they are spoken")
        .accessibilityValue(store.playerWords ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }

    private var seekBar: some View {
        let d = max(engine.duration, 1)
        let p = scrubbing ?? engine.position
        return VStack(spacing: 4) {
            Slider(value: Binding(get: { p }, set: { scrubbing = $0 }), in: 0...d, onEditingChanged: { editing in
                if !editing, let s = scrubbing { engine.seek(to: s); scrubbing = nil }
            })
            .tint(Color.soiGold)
            .accessibilityLabel("Position")
            .accessibilityValue("\(clock(p)) of \(clock(d))")
            HStack {
                Text(clock(p))
                Spacer()
                Text("-" + clock(max(0, d - p)))
            }
            .font(.jakarta(12, .semibold, relativeTo: .caption).monospacedDigit())
            .foregroundStyle(Color.soiMuted)
            .accessibilityHidden(true)
        }
    }

    private var controls: some View {
        HStack {
            control("backward.end.fill", "Previous article", 20) { engine.previous() }
            Spacer()
            control("gobackward.10", "Back 10 seconds", 22) { engine.skip(-10) }
            Spacer()
            Button { engine.toggle() } label: {
                ZStack {
                    if engine.loading { ProgressView().tint(Color.soiTeal) } else {
                        Image(systemName: engine.playing ? "pause.fill" : "play.fill")
                            .font(.system(size: 30, weight: .bold))
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
                .foregroundStyle(Color.soiTeal)
                .frame(width: 80, height: 80)
                .background(Color.soiGold, in: .circle)
                .shadow(color: Color.soiGold.opacity(0.4), radius: 14, y: 6)
            }
            .buttonStyle(.press)
            .accessibilityLabel(engine.playing ? "Pause" : "Play")
            .sensoryFeedback(.impact(weight: .medium), trigger: engine.playing)
            Spacer()
            control("goforward.10", "Forward 10 seconds", 22) { engine.skip(10) }
            Spacer()
            control("forward.end.fill", "Next article", 20, enabled: engine.nextTrack != nil) { engine.next() }
        }
        .foregroundStyle(Color.soiInk)
    }

    private func control(_ icon: String, _ label: String, _ size: CGFloat, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: size, weight: .semibold)).frame(width: 48, height: 48)
        }
        .buttonStyle(.press)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }

    private func countdown(_ c: Int, _ n: Track) -> some View {
        HStack(spacing: 12) {
            Text("Next in \(c) s · \(n.title)")
                .font(.jakarta(13.5, .semibold, relativeTo: .subheadline))
                .foregroundStyle(Color.soiInk)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentTransition(.numericText(countsDown: true))
            Button("Play now") { engine.playNow() }.buttonStyle(.borderedProminent).tint(Color.soiAccent)
            Button("Cancel") { engine.cancelCountdown() }.buttonStyle(.bordered).tint(Color.soiAccent)
        }
        .font(.jakarta(13, .bold, relativeTo: .footnote))
        .padding(12)
        .background(Color.soiGold.opacity(0.18), in: .rect(cornerRadius: 16))
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func bottomCards(_ t: Track) -> some View {
        HStack(spacing: 10) {
            card("Speed", value: rateLabel(store.rate), icon: "speedometer") { speed = true }
            card("Sleep", value: sleepValue, icon: "moon") { sleep = true }
            card("Article", value: "Open", icon: "doc.text") {
                dismiss()
                router.go(.issue(slug: t.slug, article: t.id))
            }
        }
    }

    private var sleepValue: String {
        switch engine.sleep {
        case .off: "Off"
        case .endOfArticle: "End"
        default: "\(engine.sleep.minutes) min"
        }
    }

    private func card(_ title: String, value: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.soiAccent)
                Text(value).font(.jakarta(14, .bold, relativeTo: .subheadline)).foregroundStyle(Color.soiInk)
                Text(title).font(.jakarta(11.5, .medium, relativeTo: .caption)).foregroundStyle(Color.soiMuted)
            }
            .frame(maxWidth: .infinity, minHeight: 82)
            .background(Color.soiCard, in: .rect(cornerRadius: 18))
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

/// One article in the player's carousel: a nature photo with its number in gold.
private struct PlayerCard: View {
    let track: Track
    let photo: String
    let current: Bool

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Photo(photo, maxPixel: 700)
            LinearGradient(colors: [.clear, Color.soiTealDark.opacity(0.85)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Text(track.num).font(.cita(44, relativeTo: .largeTitle)).foregroundStyle(Color.soiGold)
                Text(track.title).font(.cita(15, bold: true, relativeTo: .headline)).foregroundStyle(.white).lineLimit(3)
            }
            .padding(16)
        }
        .aspectRatio(0.78, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(current ? Color.soiGold : .clear, lineWidth: 2))
        .shadow(color: .black.opacity(0.18), radius: 16, y: 10)
    }
}

/// The words as they are spoken: the sentence before, the one being read in dark ink, and the next few.
private struct Lyrics: View {
    let article: Article
    @Environment(AudioEngine.self) private var engine
    @Environment(Store.self) private var store
    @State private var texts: [String] = []

    var body: some View {
        // read slightly ahead, so the line is up before the voice reaches it
        let k = max(0, article.sentence(at: engine.position + 0.45 * store.rate))
        VStack(alignment: .leading, spacing: 14) {
            ForEach(lines(k), id: \.self) { i in
                Text(texts[i].trimmingCharacters(in: .whitespacesAndNewlines))
                    .font(.cita(i == k ? 22 : 19, bold: i == k, relativeTo: .title3))
                    .foregroundStyle(i == k ? Color.soiInk : Color.soiMuted.opacity(i < k ? 0.45 : 0.7))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture { if i < article.starts.count { engine.seek(to: article.starts[i]) } }
                    .accessibilityAddTraits(i == k ? .isSelected : [])
            }
        }
        .animation(.soiSmooth, value: k)
        .frame(maxHeight: .infinity, alignment: .top)
        .clipped()
        .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.75), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        .task(id: article.id) { texts = article.sentenceTexts }
    }

    private func lines(_ k: Int) -> [Int] {
        guard !texts.isEmpty else { return [] }
        let lo = max(0, k - 1), hi = min(texts.count - 1, k + 5)
        guard lo <= hi else { return [] }
        return Array(lo...hi)
    }
}
