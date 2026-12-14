import SwiftUI
import Observation

/// Every place the app can open. Screens push these onto the current tab, so Back always works.
enum Route: Hashable {
    case issue(slug: String, article: String? = nil, at: Double? = nil, tab: String? = nil)
    case quotes(String? = nil)
    case gems
    case quiz(String)
    case topics(String? = nil)
    case search
    case downloads
    case about(String? = nil)
    case contact(String? = nil)
    case signIn
    case welcome
    case video(String)
    case designer
    case pdf(url: String, title: String)
    case widgets
}

enum AppTab: Hashable, CaseIterable {
    case home, archive, saved, profile
}

/// The tabs, each with its own stack of screens, the menu and the short messages at the bottom.
@MainActor @Observable
final class Router {
    var tab: AppTab = .home
    var home: [Route] = []
    var archive: [Route] = []
    var saved: [Route] = []
    var profile: [Route] = []
    var menuOpen = false
    private(set) var toast: String?
    @ObservationIgnored private var toastTask: Task<Void, Never>?

    func path(_ t: AppTab) -> Binding<[Route]> {
        Binding(get: { [self] in stack(t) }, set: { [self] in setStack(t, $0) })
    }

    private func stack(_ t: AppTab) -> [Route] {
        switch t {
        case .home: home
        case .archive: archive
        case .saved: saved
        case .profile: profile
        }
    }

    private func setStack(_ t: AppTab, _ v: [Route]) {
        switch t {
        case .home: home = v
        case .archive: archive = v
        case .saved: saved = v
        case .profile: profile = v
        }
    }

    /// open a place: the tabs' own screens switch tab, everything else opens on top of the current tab
    func go(_ r: Route) {
        menuOpen = false
        setStack(tab, stack(tab) + [r])
    }

    /// swap the screen on top for another (moving between issues of the same year)
    func replaceTop(_ r: Route) {
        var s = stack(tab)
        if s.isEmpty { s = [r] } else { s[s.count - 1] = r }
        setStack(tab, s)
    }

    /// open a place from the iPad sidebar or a keyboard shortcut: on its own, at the root of Home
    func jump(_ r: Route) {
        menuOpen = false
        tab = .home
        home = [r]
    }

    func show(_ t: AppTab) {
        menuOpen = false
        if tab == t { setStack(t, []) } else { tab = t }
    }

    func say(_ text: String) {
        toastTask?.cancel()
        withAnimation(.soiSnappy) { toast = text }
        UIAccessibility.post(notification: .announcement, argument: text)
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            withAnimation(.soiSmooth) { self?.toast = nil }
        }
    }
}
