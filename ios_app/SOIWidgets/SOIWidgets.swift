import WidgetKit
import SwiftUI
import AppIntents

// Spirit of Islam's widgets and its Control Center control. They read the snapshot the app writes
// (Shared/WidgetShared.swift) and never reach the internet themselves.

@main
struct SOIWidgetBundle: WidgetBundle {
    init() {
        WidgetStore.registerFonts()
    }

    var body: some Widget {
        QuoteWidget()
        ListeningWidget()
        LatestIssueWidget()
        StreakWidget()
        PlayControl()
    }
}

struct SnapEntry: TimelineEntry {
    let date: Date
    let snap: WidgetSnapshot
}

/// One entry now and one at each of the next six midnights, so the quote changes every day
/// even when the app is not opened.
struct SnapProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapEntry {
        SnapEntry(date: Date(), snap: WidgetStore.sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapEntry) -> Void) {
        completion(SnapEntry(date: Date(), snap: WidgetStore.read() ?? WidgetStore.sample))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapEntry>) -> Void) {
        let snap = WidgetStore.read() ?? WidgetStore.sample
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var entries = [SnapEntry(date: Date(), snap: snap)]
        for i in 1...6 {
            if let d = cal.date(byAdding: .day, value: i, to: today) { entries.append(SnapEntry(date: d, snap: snap)) }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct QuoteWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SOIQuote", provider: SnapProvider()) { e in
            QuoteEntry(entry: e)
        }
        .configurationDisplayName("Quote of the day")
        .description("A new quote from the magazine every day, on a nature photo.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
        // StandBy keeps the photo behind the quote
        .containerBackgroundRemovable(false)
    }
}

private struct QuoteEntry: View {
    @Environment(\.widgetFamily) private var family
    let entry: SnapEntry

    var body: some View {
        QuoteWidgetView(quote: entry.snap.quote(at: entry.date), family: family)
    }
}

struct ListeningWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SOIListening", provider: SnapProvider()) { e in
            ListeningEntry(entry: e)
        }
        .configurationDisplayName("Continue listening")
        .description("The article you were listening to, with play and pause.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

private struct ListeningEntry: View {
    @Environment(\.widgetFamily) private var family
    let entry: SnapEntry

    var body: some View {
        ListeningWidgetView(listening: entry.snap.listening, family: family)
    }
}

struct LatestIssueWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SOILatest", provider: SnapProvider()) { e in
            LatestEntry(entry: e)
        }
        .configurationDisplayName("Latest issue")
        .description("The newest issue of the magazine, to read and listen to.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct LatestEntry: View {
    @Environment(\.widgetFamily) private var family
    let entry: SnapEntry

    var body: some View {
        LatestIssueWidgetView(latest: entry.snap.latest, family: family)
    }
}

struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SOIStreak", provider: SnapProvider()) { e in
            StreakEntry(entry: e)
        }
        .configurationDisplayName("Reading streak")
        .description("How many days in a row you have read or listened.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryInline])
    }
}

private struct StreakEntry: View {
    @Environment(\.widgetFamily) private var family
    let entry: SnapEntry

    var body: some View {
        StreakWidgetView(streak: entry.snap.streak, week: entry.snap.week, gems: entry.snap.gems, family: family)
    }
}

/// "Play Spirit of Islam" for Control Center, the Lock Screen and the Action button
struct PlayControl: ControlWidget {
    static let kind = "in.co.spiritofislam.app.play"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: PlayingValue()) { playing in
            ControlWidgetToggle("Spirit of Islam", isOn: playing, action: SetPlayingIntent()) { on in
                Label(on ? "Playing" : "Paused", systemImage: on ? "pause.fill" : "play.fill")
            }
            .tint(Color.soiGold)
        }
        .displayName("Play Spirit of Islam")
        .description("Plays or pauses the article you were listening to.")
    }
}

struct PlayingValue: ControlValueProvider {
    var previewValue: Bool { false }

    func currentValue() async throws -> Bool {
        WidgetStore.read()?.listening?.playing ?? false
    }
}
