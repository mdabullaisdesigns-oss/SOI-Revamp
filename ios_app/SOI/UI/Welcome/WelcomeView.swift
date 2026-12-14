import SwiftUI
import AuthenticationServices

/// The welcome tour (Tour A): five slides on nature photos that move on by themselves, then the sign-in
/// slide. Shown once on first launch over Home, and again from the menu.
struct WelcomeView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(ContentStore.self) private var content
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    /// the slide to open on (the UI tests open each one)
    var start = 0

    private static let n = 5 // slides before the sign-in slide
    @State private var at = 0
    @State private var began = Date.now
    @State private var ready = false

    /// screenshots and VoiceOver hold each slide still: the slides never move on by themselves then
    private var auto: Bool { !UITest.on && !voiceOver }

    private static let heads = [
        ("", "", ""),
        ("The archive", "Every issue since 2013, in your pocket", "Save any issue on your phone and read it without internet."),
        ("Listen", "Listen to every article", "The text follows the voice, and it keeps playing with the screen off."),
        ("Reflect", "Wisdom to share", "Quotes on beautiful pictures to keep and send to the people you love."),
        ("Grow", "Grow a little every day", "Your progress, a short quiz after each issue, and gems as you go."),
    ]
    private static let covers = ["2026-07", "2026-09", "2026-11"]

    var body: some View {
        TimelineView(.animation(paused: !auto && ready)) { tl in
            // milliseconds since the slide showed; still pictures show the end of every movement
            let ms = auto && !reduceMotion ? tl.date.timeIntervalSince(began) * 1000 : 10_000
            let bar = auto ? min(1, tl.date.timeIntervalSince(began) / 6) : 0.35
            GeometryReader { geo in
                let safe = geo.safeAreaInsets
                ZStack {
                    ForEach(0...Self.n, id: \.self) { k in
                        slide(k, ms: k == at ? ms : 0, top: safe.top, bottom: safe.bottom, size: geo.size)
                            .opacity(k == at ? 1 : 0)
                            .allowsHitTesting(k == at)
                            .accessibilityHidden(k != at)
                    }
                    if at < Self.n {
                        bars(bar)
                            .padding(.top, safe.top + 16)
                            .padding(.horizontal, 18)
                            .frame(maxHeight: .infinity, alignment: .top)
                        controls
                            .padding(.horizontal, 20)
                            .padding(.bottom, safe.bottom + 28)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .ignoresSafeArea()
            }
        }
        .background(Color(hex: 0x10262F).ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .animation(.easeInOut(duration: 0.7), value: at)
        .gesture(DragGesture(minimumDistance: 30).onEnded { v in
            let dx = v.predictedEndTranslation.width
            if abs(dx) > 120 { show(at + (dx < 0 ? 1 : -1)) }
        })
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            guard !ready else { return }
            at = min(max(start, 0), Self.n)
            began = .now
            ready = true
        }
        .task(id: at) {
            guard auto, at < Self.n else { return }
            try? await Task.sleep(for: .milliseconds(at == 0 ? 4200 : 6500))
            guard !Task.isCancelled else { return }
            show(at + 1)
        }
    }

    private func show(_ k: Int) {
        let to = min(max(k, 0), Self.n)
        guard to != at else { return }
        at = to
        began = .now
        UIAccessibility.post(notification: .screenChanged, argument: nil)
    }

    private func done() {
        store.setWelcomed()
        dismiss()
    }

    // MARK: bars and buttons

    private func bars(_ v: Double) -> some View {
        HStack(spacing: 5) {
            ForEach(0..<Self.n, id: \.self) { k in
                Capsule().fill(.white.opacity(0.28))
                    .overlay(alignment: .leading) {
                        GeometryReader { g in
                            Capsule().fill(.white).frame(width: g.size.width * (k < at ? 1 : k == at ? v : 0))
                        }
                    }
                    .frame(height: 3)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Page \(at + 1) of \(Self.n + 1)")
    }

    private var controls: some View {
        let label = at == 0 ? "Begin" : at == Self.n - 1 ? "Get started" : "Continue"
        return HStack(spacing: 10) {
            circle("chevron.left", "Previous", fill: false) { show(at - 1) }
                .opacity(at > 0 ? 1 : 0)
                .disabled(at == 0)
                .accessibilityHidden(at == 0)
            Button { show(at + 1) } label: {
                Text(label)
                    .font(.jakarta(16, .bold, relativeTo: .headline))
                    .foregroundStyle(Color.soiTealDark)
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(Color.soiGold, in: .capsule)
                    .contentTransition(.opacity)
            }
            .buttonStyle(.press(0.98))
            circle("chevron.right", "Next", fill: true) { show(at + 1) }
        }
        .frame(maxWidth: 520)
        .sensoryFeedback(.selection, trigger: at)
    }

    private func circle(_ icon: String, _ label: String, fill: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(fill ? Color.white.opacity(0.1) : .clear, in: .circle)
                .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1.5))
        }
        .buttonStyle(.press)
        .accessibilityLabel(label)
    }

    // MARK: slides

    /// 0…1, eased: how far a movement that starts `delay` ms after the slide shows has got
    private static func p(_ ms: Double, _ delay: Double, _ len: Double) -> Double {
        let t = min(max((ms - delay) / len, 0), 1)
        return 1 - pow(1 - t, 3)
    }

    /// rises into place `delay` ms after the slide shows
    private func rise<V: View>(_ ms: Double, _ delay: Double, len: Double = 800, dy: CGFloat = 18, @ViewBuilder _ v: () -> V) -> some View {
        let t = Self.p(ms, delay, len)
        return v().opacity(t).offset(y: dy * (1 - t))
    }

    @ViewBuilder
    private func slide(_ k: Int, ms: Double, top: CGFloat, bottom: CGFloat, size: CGSize) -> some View {
        if k == Self.n {
            signSlide(ms: ms)
                .padding(.top, top + 14).padding(.bottom, bottom + 14).padding(.horizontal, 12)
        } else {
            let w = min(size.width - 40, 560)
            let room = size.height - top - 40 - bottom - 112
            let h = min(room, w * (k == 0 ? 1.3 : 1.48))
            tourCard(k, ms: ms, height: max(h, 200))
                .frame(width: w, height: max(h, 200))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, top + 40).padding(.bottom, bottom + 112)
        }
    }

    /// a tour page: one medium photo card between the story bars and the buttons, the picture at the top
    /// and the words inside the photo at the bottom
    private func tourCard(_ k: Int, ms: Double, height: CGFloat) -> some View {
        // the picture shrinks on short screens so the words always have room
        let room = height - (k > 0 ? 190 : 40)
        let scale = min(1, max(0.45, room / (k == 0 ? 230 : 260)))
        return ZStack {
            Photo(PhotoPicker().path("welcome\(k)"), maxPixel: 1100)
            LinearGradient(stops: [.init(color: Color.soiVeil.opacity(0.3), location: 0), .init(color: Color.soiVeil.opacity(0.1), location: 0.3),
                                   .init(color: Color.soiVeil.opacity(0.7), location: 0.62), .init(color: Color.soiVeil.opacity(0.95), location: 1)],
                           startPoint: .top, endPoint: .bottom)
            VStack(spacing: 0) {
                art(k, ms: ms)
                    .scaleEffect(scale)
                    .padding(.horizontal, 16).padding(.top, 22).padding(.bottom, 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if k > 0 { words(k, ms: ms).padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 28) }
            }
        }
        .clipShape(.rect(cornerRadius: 30))
    }

    @ViewBuilder
    private func art(_ k: Int, ms: Double) -> some View {
        switch k {
        case 0: logo(ms: ms, big: true)
        case 1: stack(ms: ms)
        case 2: listen(ms: ms)
        case 3: quotes(ms: ms)
        default: grow(ms: ms)
        }
    }

    private func words(_ k: Int, ms: Double) -> some View {
        let h = Self.heads[k]
        return VStack(spacing: 8) {
            rise(ms, 0) {
                Text(h.0.uppercased()).font(.jakarta(11, .heavy, relativeTo: .caption2)).tracking(1.8).foregroundStyle(Color.soiGold)
            }
            rise(ms, 150) {
                Text(h.1).font(.cita(27, relativeTo: .title)).foregroundStyle(.white).multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
            }
            rise(ms, 300) {
                Text(h.2).font(.jakarta(14, relativeTo: .subheadline)).foregroundStyle(.white.opacity(0.86))
                    .multilineTextAlignment(.center).lineSpacing(3).frame(maxWidth: 290)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// the sign-in page: one full photo card, its buttons on the photo
    private func signSlide(ms: Double) -> some View {
        ZStack {
            Photo(PhotoPicker().path("welcome-sign"), maxPixel: 1100)
            LinearGradient(stops: [.init(color: Color.soiVeil.opacity(0.55), location: 0), .init(color: Color.soiVeil.opacity(0.35), location: 0.35),
                                   .init(color: Color.soiVeil.opacity(0.78), location: 0.7), .init(color: Color.soiVeil.opacity(0.94), location: 1)],
                           startPoint: .top, endPoint: .bottom)
            VStack(spacing: 0) {
                logo(ms: ms, big: false).frame(maxHeight: .infinity)
                VStack(spacing: 8) {
                    rise(ms, 0) {
                        Text("Welcome").font(.cita(32, relativeTo: .largeTitle)).foregroundStyle(.white)
                            .accessibilityAddTraits(.isHeader)
                    }
                    rise(ms, 150) {
                        Text("Sign in to keep your progress, saved articles and gems safe with your Apple Account.")
                            .font(.jakarta(14.5, relativeTo: .subheadline)).foregroundStyle(.white.opacity(0.8))
                            .multilineTextAlignment(.center).lineSpacing(3)
                    }
                    rise(ms, 300) {
                        VStack(spacing: 14) {
                            SignInWithAppleButton(.continue) { $0.requestedScopes = [.fullName, .email] } onCompletion: { r in
                                if AppleSignIn.finish(r, store: store, router: router) { done() }
                            }
                            .signInWithAppleButtonStyle(.white)
                            .frame(height: 50)
                            .clipShape(.capsule)
                            Button("Not now – just read") { done() }
                                .font(.jakarta(14, .semibold, relativeTo: .body))
                                .foregroundStyle(.white.opacity(0.75))
                                .frame(minHeight: 44)
                        }
                        .padding(.top, 10)
                    }
                }
                .frame(maxWidth: 420)
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
        .clipShape(.rect(cornerRadius: 30))
    }

    // MARK: the pictures on each slide

    private func logo(ms: Double, big: Bool) -> some View {
        let d = big ? Self.p(ms, 100, 1400) : 1
        let line = big ? Self.p(ms, 900, 900) : 1
        let m = big ? Self.p(ms, 1100, 900) : 1
        let tag = big ? min(max((ms - 1600) / 800, 0), 1) : 1
        let type = big ? min(max((ms - 2000) / 1400, 0), 1) : 1
        let words = "Read · Listen · Reflect"
        let shown = String(words.prefix(Int((Double(words.count) * type).rounded())))
        return VStack(spacing: 0) {
            HStack(spacing: big ? 16 : 14) {
                Image("Pigeon").resizable().interpolation(.high).scaledToFit().frame(width: big ? 82 : 64)
                    .opacity(d).offset(x: -14 * (1 - d), y: 10 * (1 - d))
                Rectangle()
                    .fill(big ? AnyShapeStyle(LinearGradient(colors: [Color.soiGold.opacity(0), .soiGold, Color.soiGold.opacity(0)], startPoint: .top, endPoint: .bottom))
                              : AnyShapeStyle(Color.white.opacity(0.35)))
                    .frame(width: 1.5, height: (big ? 70 : 56) * line)
                Image("SOIMark").resizable().scaledToFit().frame(width: big ? 116 : 92)
                    .opacity(m).offset(y: 18 * (1 - m))
            }
            .accessibilityElement()
            .accessibilityLabel("Spirit of Islam")
            .accessibilityAddTraits(.isImage)
            if big {
                Text("TOWARDS GLOBAL PEACE & SPIRITUAL LIVING")
                    .font(.jakarta(11, relativeTo: .caption2)).tracking(2.2)
                    .foregroundStyle(Color.soiCream)
                    .multilineTextAlignment(.center)
                    .opacity(tag)
                    .padding(.top, 18)
                ZStack(alignment: .leading) {
                    Text(words).foregroundStyle(.clear)
                    Text(shown).foregroundStyle(Color.soiGold)
                }
                .font(.jakarta(15, .bold, relativeTo: .body)).tracking(0.6)
                .padding(.top, 14)
                .accessibilityElement()
                .accessibilityLabel(words)
            }
        }
        .frame(width: big ? 300 : nil)
    }

    private func cover(_ slug: String, _ w: CGFloat) -> some View {
        Cover(slug: slug, width: w, radius: 6, shadow: false)
            .shadow(color: .black.opacity(0.55), radius: 20, y: 18)
    }

    private func stack(ms: Double) -> some View {
        let f = Self.p(ms, 300, 1000)
        let r = Self.p(ms, 0, 800)
        return ZStack {
            ForEach(0..<2, id: \.self) { k in
                let dir = k == 0 ? -1.0 : 1.0
                cover(Self.covers[k], 130)
                    .scaleEffect(1 - 0.1 * f)
                    .rotationEffect(.degrees(12 * dir * f))
                    .offset(x: 52 * dir * f)
            }
            cover(Self.covers[2], 130).opacity(r).offset(y: 18 * (1 - r))
        }
        .frame(width: 210, height: 250)
        .accessibilityHidden(true)
    }

    private func listen(ms: Double) -> some View {
        rise(ms, 0, len: 900, dy: 30) {
            VStack(spacing: 10) {
                cover(Self.covers[2], 72)
                Text("The Superior Solution").font(.cita(16)).foregroundStyle(Color.soiTealDark)
                TourWave(count: 15, still: !auto || reduceMotion)
                Image(systemName: "pause.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(Color.soiTealDark)
                    .frame(width: 46, height: 46)
                    .background(Color.soiGold, in: .circle)
            }
            .padding(.horizontal, 16).padding(.top, 18).padding(.bottom, 16)
            .frame(width: 190)
            .background(.white, in: .rect(cornerRadius: 22))
            .shadow(color: .black.opacity(0.5), radius: 24, y: 24)
            .rotationEffect(.degrees(-3))
        }
        .accessibilityHidden(true)
    }

    private func quotes(ms: Double) -> some View {
        let short = content.quotes.filter { $0.text.count < 60 && $0.text.count > 25 && $0.hadith.isEmpty }
        var a = "A mistake turns into a virtue when it gives rise to humility within a person.", b = ""
        if short.count >= 2 {
            let k = Int(Clock.now.timeIntervalSince1970 / 86400) % short.count
            a = short[k].text
            b = short[(k + 7) % short.count].text
        }
        func card(_ t: String, gold: Bool, small: String? = nil) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: "quote.opening")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(gold ? Color.soiTealDark : Color.soiCrimson)
                Text(t).font(.cita(16)).foregroundStyle(Color.soiTealDark).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                if let small {
                    Text(small).font(.jakarta(10.5, .bold)).foregroundStyle(Color.soiTealDark).padding(.top, 4)
                }
            }
            .padding(16)
            .frame(width: 200, alignment: .leading)
            .background(gold ? Color.soiGold : .white, in: .rect(cornerRadius: 18))
            .shadow(color: .black.opacity(0.5), radius: 22, y: 22)
        }
        return ZStack {
            rise(ms, 0, len: 900, dy: 30) { card(a, gold: false, small: "Share as a picture ›").rotationEffect(.degrees(-4)) }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.top, 4)
            if !b.isEmpty {
                rise(ms, 350, len: 900, dy: 30) { card(b, gold: true).rotationEffect(.degrees(4)) }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }
        }
        .frame(width: 250, height: 250)
        .accessibilityHidden(true)
    }

    private func grow(ms: Double) -> some View {
        let r = Self.p(ms, 300, 2000)
        let g = Self.p(ms, 1400, 700)
        return VStack(spacing: 18) {
            ZStack {
                Circle().stroke(.white.opacity(0.18), lineWidth: 15.6)
                Circle().trim(from: 0, to: 0.72 * r)
                    .stroke(Color.soiGold, style: StrokeStyle(lineWidth: 15.6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("72%").font(.cita(38)).foregroundStyle(.white)
            }
            .padding(14)
            .frame(width: 170, height: 170)
            HStack(spacing: 8) {
                Image(systemName: "diamond").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.soiGold)
                Text("+40 gems this week").font(.jakarta(13, .bold)).foregroundStyle(.white)
            }
            .padding(.horizontal, 16).padding(.vertical, 9)
            .background(.white.opacity(0.14), in: .capsule)
            .opacity(g)
            .offset(y: 18 * (1 - g))
        }
        .accessibilityHidden(true)
    }
}

/// the gold sound wave on the Listen card
private struct TourWave: View {
    let count: Int
    var still = false

    var body: some View {
        TimelineView(.animation(paused: still)) { tl in
            let ph0 = still ? 0.25 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.1) / 1.1
            HStack(spacing: 3) {
                ForEach(0..<count, id: \.self) { k in
                    let h = 6 + (22 * abs(sin(Double(k) * 1.9) * cos(Double(k) * 0.7))).rounded()
                    let ph = (ph0 + Double(k % 5) * 0.12 / 1.1).truncatingRemainder(dividingBy: 1)
                    let s = 0.55 + 0.45 * (0.5 + 0.5 * cos(ph * 2 * .pi))
                    Capsule().fill(Color.soiGold).frame(width: 3.5, height: h * s)
                }
            }
            .frame(height: 32)
        }
    }
}

/// Sign in with Apple, shared by the sign-in sheet and the welcome tour. The account lives on this phone;
/// Apple gives the name and email only the first time, so what was known before is kept.
@MainActor
enum AppleSignIn {
    /// true once signed in
    static func finish(_ result: Result<ASAuthorization, any Error>, store: Store, router: Router) -> Bool {
        switch result {
        case .success(let auth):
            guard let c = auth.credential as? ASAuthorizationAppleIDCredential else { return false }
            let old = store.account
            let name = [c.fullName?.givenName, c.fullName?.familyName].compactMap { $0 }.joined(separator: " ")
            store.setAccount(Account(name: name.isEmpty ? (old?.name ?? "") : name,
                                     email: c.email ?? old?.email ?? "",
                                     photo: nil,
                                     since: old?.since ?? Clock.now,
                                     appleID: c.user))
            let first = store.account?.name.split(separator: " ").first.map(String.init) ?? ""
            router.say(first.isEmpty ? "Signed in. Welcome" : "Signed in. Welcome, \(first)")
            return true
        case .failure(let e):
            if (e as? ASAuthorizationError)?.code != .canceled { router.say("Could not sign in. Please try again") }
            return false
        }
    }
}
