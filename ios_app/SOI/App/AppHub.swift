import SwiftUI
import WidgetKit
import UIKit

/// The app's one player, content and navigation, for the work that starts outside a screen: Siri and
/// Shortcuts, the widgets' buttons, the Control Center control, links (soi://…) and notifications.
/// SOIApp sets these as it starts, also when the system starts the app in the background for an intent.
@MainActor
enum AppHub {
    static var engine: AudioEngine?
    static var content: ContentStore?
    static var store: Store?
    static var router: Router?

    private static func loaded() async -> ContentStore? {
        guard let content else { return nil }
        await content.load()
        return content
    }

    // MARK: playing

    static func toggle() async {
        guard let engine else { return }
        await setPlaying(!engine.playing)
    }

    static func setPlaying(_ on: Bool) async {
        guard let engine else { return }
        if !on {
            engine.pause()
        } else {
            if engine.track == nil { await engine.restore() }
            if engine.track == nil {
                _ = await playLatest()
            } else {
                engine.play()
            }
        }
        await WidgetBridge.update()
    }

    /// the first recording of the newest issue; its title, or nil when the issue has no recording
    @discardableResult
    static func playLatest() async -> String? {
        guard let slug = await loaded()?.latest?.slug else { return nil }
        return await playIssue(slug)
    }

    @discardableResult
    static func playIssue(_ slug: String) async -> String? {
        guard let engine, let issue = await IssueLoader.shared.load(slug), let a = issue.withAudio.first else { return nil }
        engine.play(issue, a)
        await WidgetBridge.update()
        return a.title
    }

    // MARK: places

    static func open(_ r: Route) {
        guard let router else { return }
        router.menuOpen = false
        router.tab = .home
        router.home = [r]
    }

    /// soi://issue/<slug>[/<article>], soi://player, soi://quotes, soi://search, soi://profile
    static func open(_ url: URL) async {
        guard url.scheme == "soi", let router else { return }
        let parts = url.pathComponents.filter { $0 != "/" }
        switch url.host() {
        case "issue":
            guard let slug = parts.first else { return }
            if await loaded()?.issue(slug) != nil {
                open(.issue(slug: slug, article: parts.count > 1 ? parts[1] : nil))
            } else if let web = URL(string: "\(SOIConfig.site)/issues/\(slug)/") {
                // an issue newer than this version of the app: read it on the website
                _ = await UIApplication.shared.open(web)
            }
        case "player":
            if engine?.track == nil { await engine?.restore() }
            if engine?.track != nil { engine?.playerOpen = true }
        case "quotes": open(.quotes())
        case "search": open(.search)
        case "profile": router.menuOpen = false; router.tab = .profile; router.profile = []
        default: break
        }
    }
}
