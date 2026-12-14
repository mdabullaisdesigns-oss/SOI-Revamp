import SwiftUI
import AVFoundation

@main
struct SOIApp: App {
    @State private var content = ContentStore()
    @State private var store: Store
    @State private var router = Router()
    @State private var clips = ClipPlayer()
    @State private var engine: AudioEngine

    init() {
        // UI tests start from a clean slate in their own store, so screenshots never show this phone's reading
        if UITest.on {
            let name = "soi.uitest"
            let d = UserDefaults(suiteName: name) ?? .standard
            d.removePersistentDomain(forName: name)
            let st = Store(defaults: d)
            _store = State(initialValue: st)
            _engine = State(initialValue: AudioEngine(store: st))
        } else {
            let st = Store()
            _store = State(initialValue: st)
            _engine = State(initialValue: AudioEngine(store: st))
        }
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
                .preferredColorScheme(UITest.dark ? .dark : nil)
                .task {
                    await content.load()
                    UITest.seed(store: store, content: content)
                    if UITest.on {
                        await UITest.stage(engine: engine, router: router, content: content)
                    } else {
                        await engine.restore()
                    }
                }
        }
    }
}

/// Switches the UI tests use (launch arguments), so screenshots are the same on every run.
enum UITest {
    static var on: Bool { UserDefaults.standard.bool(forKey: "SOI_UITEST") }
    static var dark: Bool { UserDefaults.standard.bool(forKey: "SOI_DARK") }

    /// `-SOI_PLAYING YES`: the second recorded article of the latest issue, playing, 38% in.
    /// `-SOI_OPEN issue | article | player`: opens that screen straight away.
    @MainActor static func stage(engine: AudioEngine, router: Router, content: ContentStore) async {
        let d = UserDefaults.standard
        guard let slug = content.latest?.slug, let issue = await IssueLoader.shared.load(slug) else { return }
        let rec = issue.withAudio
        let a = rec.count > 1 ? rec[1] : rec.first
        if d.bool(forKey: "SOI_PLAYING"), let a {
            engine.preview(issue, a, at: a.dur * 0.38)
        }
        switch d.string(forKey: "SOI_OPEN") {
        case "issue": router.go(.issue(slug: slug))
        case "article": if let a { router.go(.issue(slug: slug, article: a.id)) }
        case "player": engine.playerOpen = true
        default: break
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
