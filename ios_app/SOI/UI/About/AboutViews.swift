import SwiftUI

/// The "sheet pages": About Spirit of Islam (with Our founder and The SOI team), the designer's page and
/// Contact us. Each has a nature photo on top and a cream sheet that slides over it.
struct SheetPage<Content: View>: View {
    let photo: String
    var short = false
    var title: String
    var hero: AnyView? = nil
    @ViewBuilder var content: Content
    @State private var solid = false

    var body: some View {
        let h: CGFloat = short ? 220 : 300
        ScrollView {
            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    Photo(natureAsset(photo), maxPixel: 1200)
                    LinearGradient(stops: [.init(color: Color.soiVeil.opacity(0.35), location: 0), .init(color: Color.soiVeil.opacity(0.05), location: 0.4),
                                           .init(color: Color.soiVeil.opacity(0.45), location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                    if let hero { hero.padding(.bottom, 54) }
                }
                .frame(height: h)
                .clipped()
                VStack(alignment: .leading, spacing: 0) {
                    Capsule().fill(Color.soiInk.opacity(0.16)).frame(width: 40, height: 4)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 9).padding(.bottom, 17)
                        .accessibilityHidden(true)
                    content
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .background(Color.soiBackground, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
                .offset(y: -28)
            }
        }
        .background(Color.soiBackground)
        .ignoresSafeArea(edges: .top)
        .scrollDismissesKeyboard(.interactively)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > h - 110 } action: { _, v in
            withAnimation(.easeInOut(duration: 0.18)) { solid = v }
        }
        .navigationTitle(solid ? title : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(solid ? .visible : .hidden, for: .navigationBar)
        .toolbarColorScheme(solid ? nil : .dark, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
    }
}

// MARK: text styles of the pages

private struct PgKicker: View {
    let text: String
    var color = Color.soiKicker
    var body: some View {
        Text(text.uppercased()).font(.jakarta(11.5, .heavy, relativeTo: .caption)).tracking(1.6).foregroundStyle(color)
    }
}

private struct PgH1: View {
    let text: String
    var body: some View {
        Text(text).font(.cita(32, relativeTo: .largeTitle)).foregroundStyle(Color.soiInk)
            .padding(.top, 6).padding(.bottom, 14)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct PgH2: View {
    let text: String
    var body: some View {
        Text(text).font(.cita(23, relativeTo: .title2)).foregroundStyle(Color.soiInk)
            .padding(.top, 30).padding(.bottom, 12)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct PgP: View {
    let text: String
    var color = Color.soiText
    var bottom: CGFloat = 12
    var body: some View {
        Text(text).font(.jakarta(15.5, relativeTo: .body)).foregroundStyle(color).lineSpacing(5)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, bottom)
    }
}

/// the big teal (or outlined) buttons at the end of a page
struct PgButton: View {
    let label: String
    var line = false
    let action: () -> Void

    init(_ label: String, line: Bool = false, action: @escaping () -> Void) {
        self.label = label
        self.line = line
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.jakarta(15, .bold, relativeTo: .body))
                .foregroundStyle(line ? Color.soiAccent : .white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(line ? Color.clear : Color.soiTeal, in: .rect(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(line ? Color.soiAccent : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.press(0.98))
    }
}

private func card<V: View>(pad: CGFloat = 18, radius: CGFloat = 20, @ViewBuilder _ v: () -> V) -> some View {
    v()
        .padding(pad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.soiCard, in: .rect(cornerRadius: radius))
        .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Color.soiLine))
}

// MARK: About

struct AboutView: View {
    /// "founder" or "team" scrolls there after the page opens
    var part: String?
    @Environment(Router.self) private var router

    private static let cover = [
        ("Islamic Teachings", "Understanding the Quran, Sunnah and the fundamental principles of Islam."),
        ("God-Realization", "Reflecting on the Creator, the purpose of life and the signs of God in the universe."),
        ("Spiritual Development", "Purification of the heart, sincerity, humility and strengthening one’s relationship with God."),
        ("Global Peace", "Promoting tolerance, forgiveness, peaceful coexistence and harmony among communities."),
        ("Personality Development", "Cultivating positive thinking, patience, wisdom and intellectual maturity."),
        ("Contemporary Issues", "Exploring modern challenges, science, society and human relationships in the light of Islamic teachings."),
        ("Life and the Hereafter", "Reflecting on life’s purpose, accountability, death and the eternal life to come."),
    ]
    private static let team = [
        ("Editor-in-Chief", "Prof. Farida Khanam"),
        ("Publisher", "Fathima Sarah"),
        ("Editorial Director", "Dr. Naghma Siddiqi"),
        ("Senior Editor", "Mohammad Usman"),
        ("Deputy Editor", "Subia Kauser"),
        ("Advisor", "Inayathullah Umri"),
        ("Advisor", "Prof. Zaheeruddin"),
    ]

    var body: some View {
        ScrollViewReader { reader in
            SheetPage(photo: "n36", title: "About Spirit of Islam", hero: AnyView(logo)) {
                PgKicker(text: "About us")
                PgH1(text: "Spirit of Islam Magazine")
                PgP(text: "Spirit of Islam (SOI) is an English-language magazine based on the teachings, writings and intellectual approach of the late Maulana Wahiduddin Khan (1925–2021), a renowned Islamic scholar and founder of the Centre for Peace and Spirituality (CPS International).")
                PgP(text: "The magazine aims to present the true spirit of Islam in a contemporary, thoughtful and accessible manner, drawing inspiration from the Quran and the Sunnah. It seeks to develop a deeper understanding of religion by encouraging reflection, reason, spirituality and positive thinking.")
                PgH2(text: "What does it cover?")
                topics
                VStack(alignment: .leading, spacing: 10) {
                    PgKicker(text: "Our vision", color: .soiGold)
                    PgP(text: "Through its articles and thought-provoking insights, Spirit of Islam seeks to inspire readers to become spiritually awakened, intellectually developed and positive-minded individuals who contribute towards a peaceful and better society.", color: .soiCream, bottom: 0)
                    PgP(text: "The magazine is intended not only for Muslims but also for anyone interested in understanding Islam, spirituality, peace and the purpose of human existence.", color: .soiCream, bottom: 0)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.soiTeal, in: .rect(cornerRadius: 22))
                .padding(.top, 26)

                PgH2(text: "Our founder").id("founder")
                card {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Maulana Wahiduddin Khan").font(.cita(20, relativeTo: .title3)).foregroundStyle(Color.soiInk)
                        Text("1925–2021").font(.jakarta(12, .semibold, relativeTo: .caption)).foregroundStyle(Color.soiMuted)
                            .padding(.top, 2).padding(.bottom, 10)
                        PgP(text: "Born in Azamgarh, Uttar Pradesh. Trained in classical Islamic learning, he went on to study modern science and thought on his own, and spent his life showing that faith and reason do not conflict. In 1976 he started Al-Risala, an Urdu monthly, and in 2001 he founded the Centre for Peace and Spirituality (CPS International). He wrote more than two hundred books, among them a translation of and commentary on the Quran.")
                        PgP(text: "He received the Padma Bhushan in 2000 and the Padma Vibhushan in 2021. His central message, that peace is the heart of Islam and that patience and positive thinking can turn every problem into an opportunity, is the message this magazine carries on.", bottom: 0)
                    }
                }

                PgH2(text: "The SOI team").id("team")
                PgP(text: "Spirit of Islam is prepared by a team trained and guided by Maulana Wahiduddin Khan.", color: .soiMuted)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(Indexed.list(Self.team)) { t in
                        card(pad: 14, radius: 16) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(t.value.0).font(.jakarta(11, .semibold, relativeTo: .caption)).tracking(0.44).foregroundStyle(Color.soiKicker)
                                Text(t.value.1).font(.jakarta(14, .semibold, relativeTo: .body)).foregroundStyle(Color.soiInk)
                            }
                            .frame(maxHeight: .infinity, alignment: .topLeading)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                Text("Spirit of Islam, Bengaluru, Karnataka, India")
                    .font(.jakarta(13.5, relativeTo: .footnote)).foregroundStyle(Color.soiMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20).padding(.bottom, 18)
                VStack(spacing: 10) {
                    PgButton("Browse the archive") { router.show(.archive) }
                    PgButton("Contact us", line: true) { router.go(.contact()) }
                }
            }
            .task {
                guard let part else { return }
                try? await Task.sleep(for: .milliseconds(380))
                withAnimation(.soiSmooth) { reader.scrollTo(part, anchor: .top) }
            }
        }
    }

    private var logo: some View {
        HStack(spacing: 12) {
            Image("Pigeon").resizable().interpolation(.high).scaledToFit().frame(height: 54)
            Rectangle().fill(.white.opacity(0.45)).frame(width: 1.5, height: 46)
            Image("SOIMark").resizable().scaledToFit().frame(height: 46)
        }
        .accessibilityElement()
        .accessibilityLabel("Spirit of Islam")
        .accessibilityAddTraits(.isImage)
    }

    /// "What does it cover?": a contents list, like the table of contents of a magazine
    private var topics: some View {
        VStack(spacing: 0) {
            ForEach(Indexed.list(Self.cover)) { item in
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text(String(format: "%02d", item.id + 1)).font(.cita(22, relativeTo: .title3)).foregroundStyle(Color.soiGold)
                        .frame(width: 40, alignment: .leading)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(item.value.0).font(.cita(18.5, relativeTo: .headline)).foregroundStyle(Color.soiInk)
                        Text(item.value.1).font(.jakarta(13.5, .medium, relativeTo: .subheadline)).foregroundStyle(Color.soiText)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 16)
                .overlay(alignment: .bottom) {
                    if item.id < Self.cover.count - 1 { Rectangle().fill(Color.soiLine).frame(height: 1) }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 18)
        .background(Color.soiCard, in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.soiLine))
    }
}

// MARK: the designer

struct DesignerView: View {
    @Environment(Router.self) private var router

    var body: some View {
        SheetPage(photo: "n44", short: true, title: "Made with care") {
            PgKicker(text: "About this app")
            PgH1(text: "Made with care")
            PgP(text: "The Spirit of Islam website and app were designed and developed by Md Abullais, with the aim of presenting the beautiful message of Islam to people everywhere, in a way that is easy to read, listen to and share.")
            PgP(text: "Have a suggestion, a comment, or a feature you would like to see? Your message helps make Spirit of Islam better.")
            PgButton("Send a suggestion") { router.go(.contact("Feedback or a suggestion")) }
                .padding(.top, 6)
        }
    }
}

// MARK: Contact

struct ContactView: View {
    var topic: String?

    var body: some View {
        SheetPage(photo: "n20", short: true, title: "Contact us") {
            PgKicker(text: "Contact us")
            PgH1(text: "How may we help you?")
            PgP(text: "A question about an article, feedback or a suggestion: we read every message and reply by email.", color: .soiMuted)
            ContactForm(topic: topic).padding(.top, 8)
        }
    }
}
