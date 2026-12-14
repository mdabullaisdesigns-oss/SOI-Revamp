import SwiftUI
import WidgetKit
import AppIntents
import UserNotifications

/// Profile › Widgets, Siri & alerts: every widget as it looks today, how to add it, the Siri phrases,
/// today's quote as a wallpaper and the new-issue alerts. The widgets drawn here are the real widget
/// faces (Shared/WidgetViews.swift) with the same snapshot the widgets read.
struct WidgetsPage: View {
    @Environment(ContentStore.self) private var content
    @Environment(Router.self) private var router
    @State private var snap = WidgetStore.read() ?? WidgetStore.sample
    @State private var wallpaper: Today.Pick?
    @State private var alerts: UNAuthorizationStatus = .notDetermined
    @State private var solid = false

    // the sizes of the widgets on a 6.3-inch iPhone
    private let small = CGSize(width: 170, height: 170)
    private let medium = CGSize(width: 364, height: 170)
    private let large = CGSize(width: 364, height: 382)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                header
                homeScreen
                lockScreen
                control
                siri
                wallpaperSection
                alertsSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y > 20 } action: { _, v in solid = v }
        .background(Color.soiBackground.ignoresSafeArea())
        .navigationTitle("Widgets, Siri & alerts")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(solid ? .visible : .automatic, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .sheet(item: $wallpaper) { p in WallpaperSheet(quote: p.quote, photo: p.photo) }
        .task {
            await WidgetBridge.update()
            snap = WidgetStore.read() ?? snap
            alerts = await NewIssues.status()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Spirit of Islam, beyond the app").kicker(11, color: .soiKicker)
            Text("On your Home Screen, Lock Screen and with Siri")
                .font(.cita(26, bold: true, relativeTo: .title))
                .foregroundStyle(Color.soiInk)
            Text("Everything here follows your reading: the quote changes every day, and the listening widget shows where you are.")
                .font(.jakarta(14, relativeTo: .body))
                .foregroundStyle(Color.soiMuted)
        }
    }

    private func title(_ t: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(t).font(.cita(21, bold: true, relativeTo: .title2)).foregroundStyle(Color.soiInk).accessibilityAddTraits(.isHeader)
            Text(sub).font(.jakarta(13.5, relativeTo: .subheadline)).foregroundStyle(Color.soiMuted).fixedSize(horizontal: false, vertical: true)
        }
    }

    /// a widget face at its real size, scaled down only when the screen is narrower
    private func tile<V: View>(_ size: CGSize, @ViewBuilder _ face: () -> V) -> some View {
        face()
            .frame(width: size.width, height: size.height)
            .clipShape(.rect(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.16), radius: 14, y: 8)
            .environment(\.colorScheme, .dark)
    }

    private var homeScreen: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("Home Screen", "Touch and hold an empty part of your Home Screen, tap Edit, then Add Widget, and choose Spirit of Islam.")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    tile(small) { QuoteWidgetView(quote: snap.quote(at: Clock.now), family: .systemSmall, inWidget: false) }
                    tile(small) { ListeningWidgetView(listening: snap.listening, family: .systemSmall, inWidget: false) }
                    tile(small) { LatestIssueWidgetView(latest: snap.latest, family: .systemSmall, inWidget: false) }
                    tile(small) { StreakWidgetView(streak: snap.streak, week: snap.week, gems: snap.gems, family: .systemSmall, inWidget: false) }
                }
                .padding(.vertical, 18)
                .padding(.horizontal, 2)
            }
            .scrollClipDisabled()
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Small widgets")
            fitted(medium) { QuoteWidgetView(quote: snap.quote(at: Clock.now), family: .systemMedium, inWidget: false) }
            fitted(medium) { ListeningWidgetView(listening: snap.listening, family: .systemMedium, inWidget: false) }
            fitted(medium) { LatestIssueWidgetView(latest: snap.latest, family: .systemMedium, inWidget: false) }
            fitted(large) { QuoteWidgetView(quote: snap.quote(at: Clock.now), family: .systemLarge, inWidget: false) }
            Label("In StandBy, the large quote stays on its nature photo while your iPhone charges on its side.", systemImage: "iphone.landscape")
                .font(.jakarta(12.5, relativeTo: .footnote))
                .foregroundStyle(Color.soiMuted)
        }
    }

    /// a wide widget, shrunk to the width there is
    private func fitted<V: View>(_ size: CGSize, @ViewBuilder _ face: @escaping () -> V) -> some View {
        GeometryReader { g in
            let k = min(1, g.size.width / size.width)
            tile(size, face)
                .scaleEffect(k, anchor: .topLeading)
        }
        .aspectRatio(size.width / size.height, contentMode: .fit)
        .frame(maxWidth: size.width)
    }

    private var lockScreen: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("Lock Screen", "Touch and hold your Lock Screen, tap Customize, then tap the space under the clock.")
            VStack(spacing: 10) {
                    StreakWidgetView(streak: snap.streak, week: snap.week, gems: snap.gems, family: .accessoryInline, inWidget: false)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                        .frame(height: 22)
                    Text(Clock.now, format: .dateTime.hour(.defaultDigits(amPM: .omitted)).minute())
                        .font(.system(size: 86, weight: .semibold, design: .rounded))
                        .padding(.vertical, -10)
                    HStack(spacing: 10) {
                        QuoteWidgetView(quote: snap.quote(at: Clock.now), family: .accessoryRectangular, inWidget: false)
                            .frame(width: 166, height: 70)
                        ListeningWidgetView(listening: snap.listening, family: .accessoryCircular, inWidget: false)
                            .frame(width: 68, height: 68)
                        StreakWidgetView(streak: snap.streak, week: snap.week, gems: snap.gems, family: .accessoryCircular, inWidget: false)
                            .frame(width: 68, height: 68)
                    }
                }
                .foregroundStyle(.white)
                .padding(.vertical, 26)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .background {
                    ZStack {
                        Photo(PhotoPicker().path("widgets-lock"), maxPixel: 1000)
                        LinearGradient(colors: [.black.opacity(0.25), .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
                    }
                }
            .environment(\.colorScheme, .dark)
            .clipShape(.rect(cornerRadius: 26, style: .continuous))
        }
    }

    private var control: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("Control Center and the Action button", "Add Play Spirit of Islam in Control Center (swipe down, tap +, Add a Control), or set it on the Action button in Settings.")
            HStack(spacing: 14) {
                Button(intent: TogglePlaybackIntent()) {
                    Image(systemName: snap.listening?.playing == true ? "pause.fill" : "play.fill")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(Color.soiTealDark)
                        .frame(width: 64, height: 64)
                        .background(Color.soiGold, in: .rect(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.press)
                .accessibilityLabel("Play or pause")
                VStack(alignment: .leading, spacing: 2) {
                    Text("Play Spirit of Islam").font(.jakarta(15, .bold, relativeTo: .headline)).foregroundStyle(Color.soiInk)
                    Text("Plays or pauses the article you were listening to, from anywhere.")
                        .font(.jakarta(13, relativeTo: .footnote)).foregroundStyle(Color.soiMuted)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.soiCard, in: .rect(cornerRadius: 20))
        }
    }

    private var siri: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("Siri and Shortcuts", "Say these to Siri, or find them in the Shortcuts app and Spotlight.")
            VStack(spacing: 0) {
                phrase("play.circle", "Play the latest article in Spirit of Islam")
                phrase("headphones", "Continue listening in Spirit of Islam")
                phrase("quote.opening", "Spirit of Islam quote of the day")
                phrase("magnifyingglass", "Search Spirit of Islam")
                phrase("book", "Read Issue \(content.latest?.number.map(String.init) ?? "") in Spirit of Islam")
                phrase("photo.on.rectangle", "Make a Spirit of Islam wallpaper", last: true)
            }
            .background(Color.soiCard, in: .rect(cornerRadius: 20))
            ShortcutsLink()
                .frame(maxWidth: .infinity)
        }
    }

    private func phrase(_ icon: String, _ text: String, last: Bool = false) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 17)).foregroundStyle(Color.soiAccent).frame(width: 24)
            Text("“\(text)”").font(.jakarta(14, .semibold, relativeTo: .body)).foregroundStyle(Color.soiInk)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
        .overlay(alignment: .bottom) { if !last { Rectangle().fill(Color.soiLine).frame(height: 1).padding(.leading, 54) } }
    }

    private var wallpaperSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("Wallpaper", "iPhone doesn't let apps change the wallpaper, so Spirit of Islam makes the picture and you choose it. In Shortcuts, “Get today's quote wallpaper” then “Set Wallpaper” changes it every morning.")
            Button {
                Task { wallpaper = await Today.quote() }
            } label: {
                Label("Today's quote as a wallpaper", systemImage: "photo.on.rectangle")
                    .font(.jakarta(15, .bold, relativeTo: .headline))
                    .foregroundStyle(Color.soiOnAccent)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Color.soiAccent, in: .capsule)
            }
            .buttonStyle(.press)
        }
    }

    private var alertsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("New issue alerts", alertsText)
            if alerts != .authorized {
                Button {
                    Task {
                        _ = await NewIssues.askForBanners()
                        alerts = await NewIssues.status()
                    }
                } label: {
                    Label(alerts == .denied ? "Turn on in Settings" : "Show alerts as banners", systemImage: "bell.badge")
                        .font(.jakarta(15, .bold, relativeTo: .headline))
                        .foregroundStyle(Color.soiAccent)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .overlay(Capsule().strokeBorder(Color.soiAccent, lineWidth: 1.5))
                }
                .buttonStyle(.press)
            }
        }
    }

    private var alertsText: String {
        switch alerts {
        case .authorized: "You'll get a notification when each new issue comes out."
        case .provisional: "New issues arrive quietly in Notification Center. Turn on banners to see them as they come."
        case .denied: "Notifications are off for Spirit of Islam. You can turn them on in Settings."
        default: "Get a notification when each new issue comes out."
        }
    }
}

extension Today.Pick: Identifiable {
    var id: String { quote.key }
}
