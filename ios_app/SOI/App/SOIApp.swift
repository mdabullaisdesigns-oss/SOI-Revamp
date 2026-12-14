import SwiftUI
import SwiftData
import CoreSpotlight
import AVFoundation
import AppIntents

@main
struct SOIApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var content: ContentStore
    @State private var store: Store
    @State private var router: Router
    @State private var clips = ClipPlayer()
    @State private var engine: AudioEngine
    @Environment(\.scenePhase) private var phase
    private let saved: ModelContainer

    init() {
        // UI tests start from a clean slate in their own store, so screenshots never show this phone's reading
        let st: Store
        if UITest.on {
            let name = "soi.uitest"
            let d = UserDefaults(suiteName: name) ?? .standard
            d.removePersistentDomain(forName: name)
            st = Store(defaults: d)
        } else {
            st = Store()
        }
        let eng = AudioEngine(store: st)
        let cs = ContentStore()
        let rt = Router()
        _store = State(initialValue: st)
        _engine = State(initialValue: eng)
        _content = State(initialValue: cs)
        _router = State(initialValue: rt)
        // Siri, the widgets' buttons, the control and links reach the same player and screens
        AppHub.store = st
        AppHub.engine = eng
        AppHub.content = cs
        AppHub.router = rt
        SOITips.start()
        // saved articles; the UI tests keep theirs in memory so every run starts empty
        // SwiftData keeps its file in Application Support, which a fresh install does not have yet
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        let config = ModelConfiguration(isStoredInMemoryOnly: UITest.on)
        saved = (try? ModelContainer(for: SavedArticle.self, configurations: config))
            ?? (try! ModelContainer(for: SavedArticle.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(content)
                .environment(store)
                .environment(router)
                .environment(clips)
                .environment(engine)
                .environment(Downloads.shared)
                .modelContainer(saved)
                .onContinueUserActivity(CSSearchableItemActionType) { activity in
                    guard let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                          let r = Spotlight.route(for: id) else { return }
                    router.show(.home)
                    router.home = [r]
                }
                .onOpenURL { url in Task { await AppHub.open(url) } }
                .preferredColorScheme(UITest.dark ? .dark : nil)
                .task {
                    await content.load()
                    UITest.seed(store: store, content: content)
                    if UITest.on {
                        await UITest.stage(engine: engine, router: router, content: content, store: store, saved: saved.mainContext)
                    } else {
                        await engine.restore()
                        Spotlight.index(content)
                        NewIssues.start(latest: content.latest?.slug)
                        SOIShortcuts.updateAppShortcutParameters()
                    }
                    await WidgetBridge.update()
                }
                .onChange(of: engine.playing) { Task { await WidgetBridge.update() } }
                .onChange(of: engine.track?.id) { Task { await WidgetBridge.update() } }
                .onChange(of: phase) { _, p in
                    if p == .background { Task { await WidgetBridge.update() } }
                }
        }
        .commands { SOICommands() }
        .backgroundTask(.appRefresh(NewIssues.taskID)) {
            await NewIssues.check()
        }
    }
}

/// Switches the UI tests use (launch arguments), so screenshots are the same on every run.
enum UITest {
    static var on: Bool { UserDefaults.standard.bool(forKey: "SOI_UITEST") }
    static var dark: Bool { UserDefaults.standard.bool(forKey: "SOI_DARK") }

    /// `-SOI_PLAYING YES`: the second recorded article of the latest issue, playing, 38% in.
    /// `-SOI_OPEN issue | article | player`: opens that screen straight away.
    @MainActor static func stage(engine: AudioEngine, router: Router, content: ContentStore, store: Store, saved: ModelContext) async {
        let d = UserDefaults.standard
        guard let slug = content.latest?.slug, let issue = await IssueLoader.shared.load(slug) else { return }
        let rec = issue.withAudio
        let a = rec.count > 1 ? rec[1] : rec.first
        if d.bool(forKey: "SOI_PLAYING"), let a {
            engine.preview(issue, a, at: a.dur * 0.38)
        }
        if d.bool(forKey: "SOI_SEED") { await seedSaved(issue, content: content, store: store, saved: saved) }
        if d.bool(forKey: "SOI_ACCOUNT") { seedAccount(slug, store: store) }
        switch d.string(forKey: "SOI_OPEN") {
        case "issue": router.go(.issue(slug: slug))
        case "article": if let a { router.go(.issue(slug: slug, article: a.id)) }
        case "player": engine.playerOpen = true
        case "archive": router.show(.archive)
        case "search": router.go(.search)
        case "quotes": router.go(.quotes())
        case "topics": router.go(.topics())
        case "topic": router.go(.topics(soiTopics.first?.name))
        case "saved": router.show(.saved)
        case "downloads": router.show(.saved); router.go(.downloads)
        case "audio": router.go(.issue(slug: slug, tab: "audio"))
        case "quiz": router.go(.issue(slug: slug)); router.go(.quiz(slug))
        case "profile": router.show(.profile)
        case "gems": router.show(.profile); router.go(.gems)
        case "signin": router.show(.profile); router.go(.signIn)
        case "welcome": router.go(.welcome)
        case "about": router.go(.about())
        case "founder": router.go(.about("founder"))
        case "contact": router.go(.contact())
        case "designer": router.go(.designer)
        case "video": router.go(.video("guide-1-read-along"))
        case "widgets": router.show(.profile); router.go(.widgets)
        case "wallpaper": router.go(.quotes())
        default: break
        }
    }

    /// with `-SOI_SEED YES`: three saved articles, two saved quotes and three recordings on the phone,
    /// one still coming in
    @MainActor static func seedSaved(_ issue: IssueData, content: ContentStore, store: Store, saved: ModelContext) async {
        for a in issue.articles.prefix(3).reversed() { saved.insert(SavedArticle(issue, a)) }
        try? saved.save()
        for q in content.quotes.prefix(2).reversed() where !store.hasQuote(q) { store.toggleQuote(q) }
        let rec = issue.withAudio
        let sizes = [5_840_000, 7_210_000, 4_380_000]
        let list = rec.prefix(3).enumerated().map { i, a in
            SavedAudio(url: a.audio!.absoluteString, slug: issue.slug, article: a.id, title: a.title, period: issue.period,
                       bytes: sizes[i % 3], at: Clock.now.addingTimeInterval(Double(-i) * 3600))
        }
        var busy: [String: Double] = [:]
        if rec.count > 3, let u = rec[3].audio { busy[u.absoluteString] = 0.42 }
        Downloads.shared.pretend(list, busy: busy)
    }

    /// `-SOI_ACCOUNT YES`: a sample reader, signed in, with a quiz taken and twelve days of reading
    @MainActor static func seedAccount(_ slug: String, store: Store) {
        let cal = Calendar.current
        let since = cal.date(from: DateComponents(year: 2026, month: 11, day: 3)) ?? Clock.now
        store.setAccount(Account(name: "Aisha Rahman", email: "aisha@example.com", photo: nil, since: since, appleID: nil))
        if store.quizBest(slug) == nil { store.finishQuiz(slug, score: 8, gems: 90) }
        for i in 0..<14 where i != 11 {
            let day = cal.date(byAdding: .day, value: -i, to: Clock.now) ?? Clock.now
            store.pretendRead("sample-reading", "day-\(i)", at: day)
        }
    }

    /// `-SOI_SEED YES`: a reader halfway through the second article of the latest issue
    @MainActor static func seed(store: Store, content: ContentStore) {
        guard on, UserDefaults.standard.bool(forKey: "SOI_SEED"), store.progress == nil,
              let i = content.latest, i.arts.count > 1 else { return }
        let a = i.arts[1]
        store.setProgress(Progress(slug: i.slug, id: a.id, title: a.title, label: i.label, t: 142, dur: 340, frac: 0.42, min: a.minutes))
        store.markRead(i.slug, i.arts[0].id)
    }
}

/// Hands the app the moment a background download finishes while it is asleep.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String,
                     completionHandler: @escaping () -> Void) {
        guard identifier == Downloads.sessionID else { completionHandler(); return }
        Downloads.shared.backgroundDone = completionHandler
    }
}
