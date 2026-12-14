import SwiftUI
import AVFoundation

@main
struct SOIApp: App {
    @State private var content = ContentStore()
    @State private var store: Store
    @State private var router = Router()
    @State private var clips = ClipPlayer()

    init() {
        // UI tests start from a clean slate in their own store, so screenshots never show this phone's reading
        if UITest.on {
            let name = "soi.uitest"
            let d = UserDefaults(suiteName: name) ?? .standard
            d.removePersistentDomain(forName: name)
            _store = State(initialValue: Store(defaults: d))
        } else {
            _store = State(initialValue: Store())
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
                .preferredColorScheme(UITest.dark ? .dark : nil)
                .task {
                    await content.load()
                    UITest.seed(store: store, content: content)
                }
        }
    }
}

/// Switches the UI tests use (launch arguments), so screenshots are the same on every run.
enum UITest {
    static var on: Bool { UserDefaults.standard.bool(forKey: "SOI_UITEST") }
    static var dark: Bool { UserDefaults.standard.bool(forKey: "SOI_DARK") }

    /// `-SOI_SEED YES`: a reader halfway through the second article of the latest issue
    @MainActor static func seed(store: Store, content: ContentStore) {
        guard on, UserDefaults.standard.bool(forKey: "SOI_SEED"), store.progress == nil,
              let i = content.latest, i.arts.count > 1 else { return }
        let a = i.arts[1]
        store.setProgress(Progress(slug: i.slug, id: a.id, title: a.title, label: i.label, t: 142, dur: 340, frac: 0.42, min: a.minutes))
        store.markRead(i.slug, i.arts[0].id)
    }
}
