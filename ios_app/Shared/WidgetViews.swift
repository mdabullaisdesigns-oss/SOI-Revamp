import SwiftUI
import WidgetKit
import AppIntents

// The widgets' faces. Built into the widget extension, and into the app for the Widgets page, which
// shows them as they look on the Home and Lock Screens. In a widget the system draws the background
// behind the margins; on the app's page the face draws it itself (`inWidget: false`).

extension View {
    @ViewBuilder
    func widgetFace<B: View>(_ inWidget: Bool, margin: CGFloat = 16, @ViewBuilder background: () -> B) -> some View {
        if inWidget {
            containerBackground(for: .widget) { background() }
        } else {
            padding(margin)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { background() }
        }
    }
}

/// a photo or cover from the widget folder, filling its space
private struct WidgetPicture: View {
    let name: String?
    var maxPixel = 900

    var body: some View {
        if let img = WidgetStore.image(name, maxPixel: maxPixel) {
            Image(uiImage: img)
                .resizable()
                .widgetAccentedRenderingMode(.desaturated)
                .scaledToFill()
        } else {
            LinearGradient(colors: [.soiTeal, .soiTealDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

/// the SOI pigeon, the brand mark on every widget
struct WidgetPigeon: View {
    var size: CGFloat = 20

    var body: some View {
        Image("Pigeon")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .widgetAccentable()
            .accessibilityHidden(true)
    }
}

// MARK: quote of the day

struct QuoteWidgetView: View {
    let quote: WidgetSnapshot.DayQuote?
    let family: WidgetFamily
    var inWidget = true

    var body: some View {
        Group {
            switch family {
            case .accessoryInline: inline
            case .accessoryRectangular: rectangular
            default: card
            }
        }
        .widgetURL(link)
    }

    private var link: URL {
        guard let q = quote, !q.slug.isEmpty else { return SOILink.quotes }
        return SOILink.issue(q.slug, article: q.article.isEmpty ? nil : q.article)
    }

    private var text: String { quote?.text ?? "" }

    private var size: CGFloat {
        let n = text.count
        switch family {
        case .systemSmall: return n < 70 ? 16 : n < 120 ? 14 : 12.5
        case .systemMedium: return n < 90 ? 19 : n < 150 ? 16.5 : 14.5
        default: return n < 90 ? 28 : n < 150 ? 24 : 21
        }
    }

    private var card: some View {
        let large = family == .systemLarge || family == .systemExtraLarge
        return VStack(alignment: .leading, spacing: large ? 10 : 6) {
            HStack(spacing: 6) {
                WidgetPigeon(size: large ? 24 : 18)
                if family != .systemSmall {
                    Text("Quote of the day").kicker(large ? 11 : 9.5).widgetAccentable()
                }
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
            Text(text)
                .font(.cita(size, relativeTo: .title3))
                .lineSpacing(size * 0.18)
                .foregroundStyle(.white)
                .minimumScaleFactor(0.55)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 1)
            if let q = quote, family != .systemSmall || q.saying {
                Text((q.by.isEmpty ? q.source : "— " + q.by) + (large && !q.by.isEmpty ? "\n" + q.source : ""))
                    .font(.jakarta(large ? 12.5 : 10.5, .semibold, relativeTo: .caption))
                    .foregroundStyle(Color.soiGold)
                    .lineLimit(large ? 3 : 1)
                    .minimumScaleFactor(0.8)
                    .widgetAccentable()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Quote of the day. \(text)" + (quote.map { $0.by.isEmpty ? "" : ", \($0.by)" } ?? ""))
        .widgetFace(inWidget) {
            ZStack {
                WidgetPicture(name: quote?.photo, maxPixel: large ? 1100 : 800)
                LinearGradient(colors: [.black.opacity(0.18), .black.opacity(0.42), .black.opacity(0.7)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label("Quote of the day", systemImage: "quote.opening")
                .font(.system(size: 11, weight: .semibold))
                .widgetAccentable()
            Text(text)
                .font(.system(size: 13.5, weight: .medium, design: .serif))
                .lineLimit(3)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetFace(inWidget, margin: 0) { Color.clear }
    }

    private var inline: some View {
        Label(text.isEmpty ? "Quote of the day" : text, systemImage: "quote.opening")
            .widgetFace(inWidget, margin: 0) { Color.clear }
    }
}

// MARK: continue listening

/// play or pause, with how far the article has got drawn round it
struct WidgetPlayButton: View {
    let playing: Bool
    let fraction: Double
    var size: CGFloat = 44

    var body: some View {
        Button(intent: TogglePlaybackIntent()) {
            ZStack {
                Circle().fill(.white.opacity(0.14))
                Circle().stroke(.white.opacity(0.22), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: max(0.02, min(1, fraction)))
                    .stroke(Color.soiGold, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .widgetAccentable()
                Image(systemName: playing ? "pause.fill" : "play.fill")
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(.white)
                    .offset(x: playing ? 0 : size * 0.03)
                    .contentTransition(.symbolEffect(.replace))
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(playing ? "Pause" : "Play")
    }
}

struct ListeningWidgetView: View {
    let listening: WidgetSnapshot.Listening?
    let family: WidgetFamily
    var inWidget = true

    private var title: String { listening?.title ?? "The latest issue" }
    private var fraction: Double { listening?.fraction ?? 0 }
    private var playing: Bool { listening?.playing ?? false }
    private var left: String {
        guard let l = listening else { return "Tap play to listen" }
        return l.minutesLeft > 0 ? "\(l.minutesLeft) min left" : l.issue
    }

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular: circular
            case .accessoryRectangular: rectangular
            case .systemMedium: medium
            default: small
            }
        }
        .widgetURL(SOILink.player)
    }

    private func cover(_ w: CGFloat) -> some View {
        WidgetPicture(name: listening?.cover, maxPixel: 400)
            .frame(width: w, height: w * 1.3)
            .clipShape(.rect(cornerRadius: 6))
            .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
            .accessibilityHidden(true)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .top) {
                cover(50)
                Spacer(minLength: 0)
                WidgetPlayButton(playing: playing, fraction: fraction, size: 46)
            }
            Spacer(minLength: 4)
            Text(listening?.kicker.isEmpty == false ? listening!.kicker : "Continue listening").kicker(9).lineLimit(1)
            Text(title)
                .font(.cita(15, bold: true, relativeTo: .headline))
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(left).font(.jakarta(10.5, .medium, relativeTo: .caption)).foregroundStyle(.white.opacity(0.72)).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetFace(inWidget) { tealBackground }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            cover(88)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("Continue listening").kicker(9.5).widgetAccentable()
                    Spacer(minLength: 0)
                    WidgetPigeon(size: 18)
                }
                Text(title)
                    .font(.cita(18, bold: true, relativeTo: .headline))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                Text(listening?.issue ?? "Spirit of Islam")
                    .font(.jakarta(11, relativeTo: .caption))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(1)
                Spacer(minLength: 2)
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Capsule().fill(.white.opacity(0.2))
                            .overlay(alignment: .leading) {
                                GeometryReader { g in
                                    Capsule().fill(Color.soiGold).frame(width: max(4, g.size.width * fraction)).widgetAccentable()
                                }
                            }
                            .frame(height: 4)
                        Text(left).font(.jakarta(10.5, .medium, relativeTo: .caption)).foregroundStyle(.white.opacity(0.72))
                    }
                    WidgetPlayButton(playing: playing, fraction: fraction, size: 42)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetFace(inWidget) { tealBackground }
    }

    private var tealBackground: some View {
        LinearGradient(colors: [.soiTeal, .soiTealDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private var circular: some View {
        Gauge(value: fraction) {
            Text("Listening")
        } currentValueLabel: {
            Image(systemName: playing ? "waveform" : "headphones")
                .font(.system(size: 17, weight: .semibold))
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
        .accessibilityLabel("Listening: \(title), \(Int(fraction * 100)) percent")
        .widgetFace(inWidget, margin: 0) { Color.clear }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 3) {
            Label(left, systemImage: "headphones")
                .font(.system(size: 11, weight: .semibold))
                .widgetAccentable()
            Text(title).font(.system(size: 14, weight: .semibold)).lineLimit(1)
            ProgressView(value: fraction)
                .progressViewStyle(.linear)
                .widgetAccentable()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetFace(inWidget, margin: 0) { Color.clear }
    }
}

// MARK: latest issue

struct LatestIssueWidgetView: View {
    let latest: WidgetSnapshot.Latest?
    let family: WidgetFamily
    var inWidget = true

    private var name: String { latest?.number.map { "Issue \($0)" } ?? "Spirit of Islam" }

    var body: some View {
        Group {
            if family == .systemSmall { small } else { medium }
        }
        .widgetURL(latest.map { $0.slug.isEmpty ? SOILink.quotes : SOILink.issue($0.slug) } ?? SOILink.quotes)
    }

    private func cover(_ w: CGFloat) -> some View {
        WidgetPicture(name: latest?.cover, maxPixel: 500)
            .frame(width: w, height: w * 1.3)
            .clipShape(.rect(cornerRadius: 7))
            .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
            .accessibilityHidden(true)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .top) {
                cover(58)
                Spacer(minLength: 0)
                WidgetPigeon(size: 20)
            }
            Spacer(minLength: 4)
            Text("Latest issue").kicker(9).widgetAccentable()
            Text(name).font(.cita(18, bold: true, relativeTo: .headline)).foregroundStyle(.white).lineLimit(1)
            Text(latest?.period ?? "").font(.jakarta(10.5, .medium, relativeTo: .caption))
                .foregroundStyle(.white.opacity(0.75)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetFace(inWidget) { background }
    }

    private var medium: some View {
        HStack(spacing: 16) {
            cover(96)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text("Latest issue").kicker(9.5).widgetAccentable()
                    Spacer(minLength: 0)
                    WidgetPigeon(size: 18)
                }
                Text(name).font(.cita(22, bold: true, relativeTo: .title2)).foregroundStyle(.white).lineLimit(1)
                Text(latest?.period ?? "").font(.jakarta(11, .medium, relativeTo: .caption)).foregroundStyle(.white.opacity(0.75)).lineLimit(1)
                if let lead = latest?.lead, !lead.isEmpty {
                    Text(lead).font(.cita(13.5, italic: true, relativeTo: .subheadline)).foregroundStyle(.white.opacity(0.9))
                        .lineLimit(2).padding(.top, 2)
                }
                Spacer(minLength: 4)
                HStack(spacing: 8) {
                    Link(destination: latest.map { SOILink.issue($0.slug) } ?? SOILink.quotes) {
                        Text("Read & Listen")
                            .font(.jakarta(12, .bold, relativeTo: .caption))
                            .foregroundStyle(Color.soiTealDark)
                            .padding(.horizontal, 14).padding(.vertical, 7)
                            .background(Color.soiGold, in: .capsule)
                            .widgetAccentable()
                    }
                    if let slug = latest?.slug, !slug.isEmpty {
                        Button(intent: PlayIssueIntent(slug: slug)) {
                            Image(systemName: "headphones")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 30, height: 30)
                                .background(.white.opacity(0.16), in: .circle)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Listen to \(name)")
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetFace(inWidget) { background }
    }

    private var background: some View {
        ZStack {
            WidgetPicture(name: latest?.photo, maxPixel: 700)
            LinearGradient(colors: [Color.soiTealDeep.opacity(0.55), Color.soiTealDeep.opacity(0.9)], startPoint: .top, endPoint: .bottom)
        }
    }
}

// MARK: reading streak

struct StreakWidgetView: View {
    let streak: Int
    let week: [Bool]
    let gems: Int
    let family: WidgetFamily
    var inWidget = true

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular: circular
            case .accessoryInline: inline
            default: small
            }
        }
        .widgetURL(SOILink.profile)
    }

    private var phrase: String {
        streak == 0 ? "Read today to start a streak" : streak == 1 ? "1 day of reading" : "\(streak)-day reading streak"
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: -1) {
                Image(systemName: "flame.fill").font(.system(size: 12, weight: .semibold)).widgetAccentable()
                Text("\(streak)").font(.system(size: 22, weight: .bold, design: .rounded)).minimumScaleFactor(0.6)
                Text(streak == 1 ? "day" : "days").font(.system(size: 9, weight: .semibold)).textCase(.uppercase)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(phrase)
        .widgetFace(inWidget, margin: 0) { Color.clear }
    }

    private var inline: some View {
        Label(phrase, systemImage: "flame")
            .widgetFace(inWidget, margin: 0) { Color.clear }
    }

    private var letters: [String] {
        let cal = Calendar.current
        let syms = cal.veryShortWeekdaySymbols
        return (0..<7).reversed().map { i in
            let d = cal.date(byAdding: .day, value: -i, to: Date()) ?? Date()
            return syms[(cal.component(.weekday, from: d) - 1 + 7) % 7]
        }
    }

    private var small: some View {
        let days = Array((Array(repeating: false, count: 7) + week).suffix(7))
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text("Reading streak").kicker(9).widgetAccentable()
                Spacer(minLength: 0)
                WidgetPigeon(size: 18)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(streak)").font(.cita(44, bold: true, relativeTo: .largeTitle)).foregroundStyle(Color.soiGold).widgetAccentable()
                Text(streak == 1 ? "day" : "days").font(.jakarta(13, .semibold, relativeTo: .subheadline)).foregroundStyle(.white.opacity(0.85))
            }
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 3) {
                        Circle()
                            .fill(days[i] ? Color.soiGold : .white.opacity(0.16))
                            .frame(width: 13, height: 13)
                            .widgetAccentable(days[i])
                        Text(letters[i]).font(.jakarta(8.5, .bold, relativeTo: .caption2)).foregroundStyle(.white.opacity(i == 6 ? 0.95 : 0.6))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 4)
            Spacer(minLength: 0)
            Label { Text("\(gems) gems") } icon: { SOIGlyph("soi.gem.fill") }
                .font(.jakarta(10.5, .semibold, relativeTo: .caption))
                .foregroundStyle(.white.opacity(0.75))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(phrase). \(gems) gems.")
        .widgetFace(inWidget) {
            LinearGradient(colors: [.soiTeal, .soiTealDeep], startPoint: .top, endPoint: .bottom)
        }
    }
}
