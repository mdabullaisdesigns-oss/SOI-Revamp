import SwiftUI
import TipKit

/// Lines under "Assalamu alaikum"; the heading already says good morning or evening.
private let greetLines: [TimeOfDay: [String]] = [
    .dawn: [
        "Start the day with one good thought.",
        "A short read to set the tone of your day.",
        "Morning is the best time to reflect. Today’s pick is ready.",
        "Begin with gratitude; the rest follows.",
    ],
    .day: [
        "A five-minute pause with a good read?",
        "A thoughtful break in the middle of the day.",
        "Something worth sharing is waiting for you.",
        "Listen to an article while you work.",
    ],
    .eve: [
        "Slow down with an article to unwind.",
        "Let the day end on a reflective note.",
        "A calm read after a long day.",
        "An evening thought is waiting for you.",
    ],
    .night: [
        "A peaceful thought before you rest.",
        "Quiet hours are good for reflection.",
        "Listen to an article and let the day settle.",
        "One gentle read, then sleep well.",
    ],
]

/// Home: the greeting under a sky that follows the time of day, then shortcuts, topics, the latest issue,
/// your day, your reading, the quote of the day and the how-to videos.
struct HomeView: View {
    @Environment(ContentStore.self) private var content
    @Environment(Store.self) private var store
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var now = Clock.now
    @State private var solid = false
    @State private var greetN = -1
    @State private var photos = PhotoPicker()

    var body: some View {
        GeometryReader { geo in
            let top = geo.safeAreaInsets.top
            let tod = TimeOfDay(now)
            ScrollView {
                VStack(spacing: 0) {
                    Sky(tod: tod, now: now, greeting: greeting(tod), top: top)
                    VStack(spacing: 0) {
                        QuickCircles()
                        TopicTrail()
                        if let latest = content.latest {
                            if let p = store.progress { ContinueCard(progress: p) }
                            LatestIssue(issue: latest, photos: photos)
                            DayPath(issue: latest)
                            YourReading()
                            QuoteSpot(now: now)
                            TipView(WidgetTip())
                                .tipBackground(Color.soiCard)
                                .padding(.horizontal, 14)
                                .padding(.top, 12)
                            GuideRow()
                        }
                    }
                    .frame(maxWidth: sizeClass == .regular ? 760 : .infinity)
                    .padding(.bottom, 32)
                }
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .top)
            .onScrollGeometryChange(for: Bool.self) { g in g.contentOffset.y + g.contentInsets.top > 24 } action: { _, s in
                withAnimation(.easeInOut(duration: 0.3)) { solid = s }
            }
            .refreshable { now = Clock.now }
            .overlay(alignment: .top) { HomeTopBar(tod: tod, solid: solid, top: top) }
        }
        .background(Color.soiBackground)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { if greetN < 0 { greetN = store.takeGreetN() } }
    }

    private func greeting(_ tod: TimeOfDay) -> String {
        // the greeting set uses 21:00 for evening (the sky turns at 20:00)
        let h = Calendar.current.component(.hour, from: now)
        let set: TimeOfDay = h < 5 ? .night : h < 12 ? .dawn : h < 17 ? .day : h < 21 ? .eve : .night
        let n = max(greetN, 0)
        if let p = store.progress, !p.title.isEmpty, n % 3 == 2 { return "Pick up “\(p.title)” where you left off." }
        let lines = greetLines[set] ?? []
        return lines.isEmpty ? "" : lines[n % lines.count]
    }
}

/// The bar over the sky: menu · logo · gems · Sign in. It turns solid, frosted, once you scroll.
struct HomeTopBar: View {
    let tod: TimeOfDay
    let solid: Bool
    let top: CGFloat
    @Environment(Router.self) private var router
    @Environment(Store.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize

    private var tint: Color {
        switch tod {
        case .dawn, .eve: Color(hex: 0x173A48, opacity: 0.92)
        case .day: Color(hex: 0x1F5A73, opacity: 0.94)
        case .night: Color(hex: 0x0B1E27, opacity: 0.94)
        }
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(logo: 36, compact: false)
            row(logo: 30, compact: true)
        }
        .padding(.horizontal, 8)
        .padding(.top, top + 6)
        .padding(.bottom, 8)
        .background {
            if solid {
                Rectangle().fill(.ultraThinMaterial).overlay(tint)
                    .shadow(color: .black.opacity(0.3), radius: 12, y: 6)
                    .transition(.opacity)
            }
        }
        .ignoresSafeArea(edges: .top)
        .environment(\.colorScheme, .dark)
    }

    private func row(logo: CGFloat, compact: Bool) -> some View {
        HStack(spacing: 4) {
            iconButton("line.3.horizontal", label: "Menu") { router.menuOpen = true }
            SOILogo(height: logo).padding(.leading, 2)
            Spacer(minLength: 8)
            iconButton("diamond", label: "Gems", color: .soiGold) { router.go(.gems) }
            if let acc = store.account {
                Button { router.show(.profile) } label: {
                    Circle().fill(Color.soiGold).frame(width: 36, height: 36)
                        .overlay(Text(String(acc.name.prefix(1))).font(.cita(17, bold: true)).foregroundStyle(Color.soiTealDeep))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.press)
                .accessibilityLabel("Your profile, \(acc.name)")
            } else {
                Button { router.go(.signIn) } label: {
                    Text("Sign in")
                        .font(.jakarta(compact ? 12 : 13, .bold, relativeTo: .subheadline))
                        .foregroundStyle(Color.soiTealDark)
                        .padding(.horizontal, compact ? 11 : 14)
                        .frame(minHeight: 36)
                        .background(Color.soiGold, in: .capsule)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.press)
                .fixedSize()
            }
        }
    }

    private func iconButton(_ symbol: String, label: String, color: Color = .soiCream, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(color)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.press(0.92))
        .accessibilityLabel(label)
    }
}

/// The greeting under a sky that follows the time of day: dawn, day, evening and night.
struct Sky: View {
    let tod: TimeOfDay
    let now: Date
    let greeting: String
    let top: CGFloat
    @Environment(Router.self) private var router

    private var gradient: Gradient {
        switch tod {
        case .dawn: Gradient(stops: [.init(color: Color(hex: 0x173A48), location: 0), .init(color: Color(hex: 0x2A6177), location: 0.38),
                                     .init(color: Color(hex: 0x6E97A3), location: 0.70), .init(color: Color(hex: 0xE9B98A), location: 1)])
        case .day: Gradient(stops: [.init(color: Color(hex: 0x1F5A73), location: 0), .init(color: Color(hex: 0x3E86A0), location: 0.6),
                                    .init(color: Color(hex: 0x8FC1CF), location: 1)])
        case .eve: Gradient(stops: [.init(color: Color(hex: 0x173A48), location: 0), .init(color: Color(hex: 0x2E5363), location: 0.45),
                                    .init(color: Color(hex: 0x8D7A6A), location: 0.80), .init(color: Color(hex: 0xC98A5B), location: 1)])
        case .night: Gradient(stops: [.init(color: Color(hex: 0x0B1E27), location: 0), .init(color: Color(hex: 0x173A48), location: 0.7),
                                      .init(color: Color(hex: 0x204E60), location: 1)])
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(longDate(now))
                .font(.jakarta(12, .medium, relativeTo: .caption))
                .tracking(0.72)
                .foregroundStyle(.white.opacity(0.85))
            VStack(alignment: .leading, spacing: 4) {
                Text("\(tod.greeting),").font(.jakarta(17, relativeTo: .headline)).foregroundStyle(.white.opacity(0.85))
                Text("Assalamu alaikum").font(.cita(34, relativeTo: .largeTitle)).foregroundStyle(.white)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .padding(.top, 8)
            Text(greeting)
                .font(.jakarta(14, relativeTo: .subheadline))
                .lineSpacing(4)
                .foregroundStyle(.white.opacity(0.88))
                .padding(.top, 8)
                .padding(.trailing, 60)
                .fixedSize(horizontal: false, vertical: true)
            Button { router.go(.search) } label: {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.soiTeal)
                    Text("Search articles, topics, Quran 51:56…")
                        .font(.jakarta(14, relativeTo: .subheadline))
                        .foregroundStyle(Color(hex: 0x53656D))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                .background(.white.opacity(0.95), in: .capsule)
                .shadow(color: .black.opacity(0.22), radius: 15, y: 12)
            }
            .buttonStyle(.press)
            .accessibilityLabel("Search articles, topics and the Quran")
            .padding(.top, 18)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(EdgeInsets(top: 78 + top, leading: 20, bottom: 22, trailing: 20))
        .background {
            ZStack(alignment: .topTrailing) {
                LinearGradient(gradient: gradient, startPoint: .top, endPoint: .bottom)
                if tod.isDark { Stars() }
                Group { if tod.isDark { Moon() } else { Sun() } }
                    .padding(.top, 70 + top)
                    .padding(.trailing, 26)
            }
            .accessibilityHidden(true)
        }
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 34, bottomTrailingRadius: 34))
    }
}

struct Sun: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(stops: [.init(color: Color(hex: 0xF6D98A, opacity: 0.35), location: 0.35),
                                             .init(color: Color(hex: 0xF6D98A, opacity: 0.25), location: 0.5),
                                             .init(color: Color(hex: 0xF6D98A, opacity: 0), location: 1)],
                                     center: .center, startRadius: 0, endRadius: 77))
                .frame(width: 154, height: 154)
            Circle()
                .fill(RadialGradient(stops: [.init(color: Color(hex: 0xFFF6D6), location: 0), .init(color: Color(hex: 0xF6D98A), location: 0.6),
                                             .init(color: Color(hex: 0xE9B866), location: 1)],
                                     center: UnitPoint(x: 0.35, y: 0.35), startRadius: 0, endRadius: 30))
                .frame(width: 54, height: 54)
        }
        .frame(width: 54, height: 54)
    }
}

/// a crescent: a pale disc with a smaller offset disc cut out of it
struct Moon: View {
    var body: some View {
        let crescent = Canvas { ctx, size in
            let r = size.width / 2
            let moon = Path(ellipseIn: CGRect(x: 0, y: 0, width: size.width, height: size.height))
            let bite = Path(ellipseIn: CGRect(x: 11, y: -7, width: size.width, height: size.height))
            let shape = moon.subtracting(bite)
            ctx.fill(shape, with: .color(Color(hex: 0xF4E7B0)))
            _ = r
        }
        crescent
            .frame(width: 46, height: 46)
            .shadow(color: Color(hex: 0xF4E7B0, opacity: 0.45), radius: 12)
    }
}

/// nine small stars that twinkle in the evening and at night (still when Reduce Motion is on)
struct Stars: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let at: [(CGFloat, CGFloat)] = [(12, 18), (28, 9), (46, 22), (62, 12), (74, 34), (88, 48), (8, 40), (54, 4), (36, 36)]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion || UITest.on)) { tl in
            let t = reduceMotion || UITest.on ? 0.25 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4) / 4
            Canvas { ctx, size in
                for (i, p) in Self.at.enumerated() {
                    let a = 0.35 + 0.65 * (0.5 + 0.5 * sin((t + Double(i) * 0.37) * 2 * .pi))
                    let c = CGPoint(x: size.width * p.0 / 100, y: size.height * p.1 / 100)
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - 1, y: c.y - 1, width: 2, height: 2)), with: .color(.white.opacity(a)))
                }
            }
        }
        .allowsHitTesting(false)
    }
}
