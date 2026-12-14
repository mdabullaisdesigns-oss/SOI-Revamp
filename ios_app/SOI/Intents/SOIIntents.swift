import AppIntents
import SwiftUI
import UniformTypeIdentifiers

// Siri, Shortcuts, Spotlight and the Action button: play the latest article, continue listening, the
// quote of the day, search, read an issue, and today's quote as a wallpaper picture for an automation.

struct PlayLatestIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource { "Play the latest article" }
    static var description: IntentDescription { IntentDescription("Plays the first recorded article of the newest issue of Spirit of Islam.") }

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        if let title = await AppHub.playLatest() {
            return .result(dialog: "Playing \u{201C}\(title)\u{201D} from Spirit of Islam.")
        }
        return .result(dialog: "The newest issue has no recording yet.")
    }
}

struct ContinueListeningIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource { "Continue listening" }
    static var description: IntentDescription { IntentDescription("Carries on with the article you were listening to, where you left it.") }

    init() {}

    func perform() async throws -> some IntentResult {
        await AppHub.setPlaying(true)
        return .result()
    }
}

struct QuoteOfTheDayIntent: AppIntent {
    static var title: LocalizedStringResource { "Quote of the day" }
    static var description: IntentDescription { IntentDescription("Shows and reads today's quote from Spirit of Islam.") }

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let q = await Today.quote()
        let words = q.map { $0.quote.text + ($0.by.isEmpty ? "" : " — \($0.by)") } ?? "There is no quote today."
        return .result(dialog: "\(words)") {
            QuoteSnippet(today: q)
        }
    }
}

struct OpenSearchIntent: AppIntent {
    static var title: LocalizedStringResource { "Search Spirit of Islam" }
    static var description: IntentDescription { IntentDescription("Opens search: articles, issues, quotes and Quran references.") }
    static var openAppWhenRun: Bool { true }

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        AppHub.open(.search)
        return .result()
    }
}

struct ReadIssueIntent: AppIntent {
    static var title: LocalizedStringResource { "Read an issue" }
    static var description: IntentDescription { IntentDescription("Opens an issue of Spirit of Islam.") }
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "Issue")
    var issue: IssueEntity

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        AppHub.open(.issue(slug: issue.id))
        return .result()
    }
}

struct MakeWallpaperIntent: AppIntent {
    static var title: LocalizedStringResource { "Get today's quote wallpaper" }
    static var description: IntentDescription {
        IntentDescription("Makes today's quote into a picture sized for this iPhone. Add Set Wallpaper after it to change your wallpaper every day.")
    }

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        guard let t = await Today.quote(), let data = Wallpaper.png(t.quote, photo: t.photo) else { throw SOIIntentError.noQuote }
        return .result(value: IntentFile(data: data, filename: "Spirit of Islam quote.png", type: .png))
    }
}

enum SOIIntentError: Error, CustomLocalizedStringResourceConvertible {
    case noQuote

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .noQuote: "There is no quote today."
        }
    }
}

/// today's quote, its writer and its photo, for Siri and the wallpaper
@MainActor
enum Today {
    struct Pick {
        let quote: Quote
        let by: String
        let photo: String?
    }

    static func quote() async -> Pick? {
        let content = AppHub.content ?? ContentStore()
        await content.load()
        guard let q = quoteOfDay(content.quotes, now: Clock.now) else { return nil }
        return Pick(quote: q, by: q.hadith == "saying" ? "Prophet Muhammad ﷺ" : q.by, photo: quotePhoto(q, photos: content.quotePhotos))
    }
}

struct QuoteSnippet: View {
    let today: Today.Pick?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let p = today?.photo, let img = ImageLoader.decode(Bundled.url(p), maxPixel: 900) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                Color.soiTeal
            }
            LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 8) {
                Image("Pigeon").resizable().scaledToFit().frame(width: 26, height: 26)
                Text(today?.quote.text ?? "")
                    .font(.cita(20, relativeTo: .title3))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                if let by = today?.by, !by.isEmpty {
                    Text("— " + by).font(.jakarta(12.5, .semibold, relativeTo: .footnote)).foregroundStyle(Color.soiGold)
                }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, minHeight: 220)
        .clipShape(.rect(cornerRadius: 20))
    }
}

// MARK: issues for Siri and Shortcuts

struct IssueEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Issue" }
    static var defaultQuery: IssueQuery { IssueQuery() }

    let id: String
    let name: String
    let period: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(period)")
    }
}

struct IssueQuery: EntityStringQuery {
    init() {}

    @MainActor
    private static func list() async -> [IssueEntity] {
        guard let c = AppHub.content else { return [] }
        await c.load()
        return c.issues.reversed().map { IssueEntity(id: $0.slug, name: $0.number.map { "Issue \($0)" } ?? $0.period, period: $0.period) }
    }

    func entities(for identifiers: [String]) async throws -> [IssueEntity] {
        let all = await Self.list()
        return identifiers.compactMap { id in all.first { $0.id == id } }
    }

    func entities(matching string: String) async throws -> [IssueEntity] {
        let s = string.lowercased()
        return await Self.list().filter { $0.name.lowercased().contains(s) || $0.period.lowercased().contains(s) || $0.id.contains(s) }
    }

    func suggestedEntities() async throws -> [IssueEntity] {
        Array(await Self.list().prefix(12))
    }
}

struct SOIShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: PlayLatestIntent(),
                    phrases: ["Play the latest article in \(.applicationName)", "Play \(.applicationName)"],
                    shortTitle: "Play latest", systemImageName: "play.circle")
        AppShortcut(intent: ContinueListeningIntent(),
                    phrases: ["Continue listening in \(.applicationName)", "Resume \(.applicationName)"],
                    shortTitle: "Continue listening", systemImageName: "headphones")
        AppShortcut(intent: QuoteOfTheDayIntent(),
                    phrases: ["\(.applicationName) quote of the day", "Quote of the day from \(.applicationName)"],
                    shortTitle: "Quote of the day", systemImageName: "quote.opening")
        AppShortcut(intent: OpenSearchIntent(),
                    phrases: ["Search \(.applicationName)", "Open \(.applicationName) search"],
                    shortTitle: "Search", systemImageName: "magnifyingglass")
        AppShortcut(intent: ReadIssueIntent(),
                    phrases: ["Read \(\.$issue) in \(.applicationName)", "Open \(\.$issue) in \(.applicationName)"],
                    shortTitle: "Read an issue", systemImageName: "book")
        AppShortcut(intent: MakeWallpaperIntent(),
                    phrases: ["Make a \(.applicationName) wallpaper"],
                    shortTitle: "Quote wallpaper", systemImageName: "photo.on.rectangle")
    }
}
