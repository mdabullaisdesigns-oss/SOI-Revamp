import SwiftUI

/// The four tabs (Home · Archive · Saved · Profile) in Apple's own tab bar, the menu that slides in from
/// the left, and the short messages at the bottom.
struct RootView: View {
    @Environment(Router.self) private var router
    @Environment(ContentStore.self) private var content
    @Environment(AudioEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var playerZoom

    var body: some View {
        ZStack {
            TabView(selection: Binding(get: { router.tab }, set: { router.show($0) })) {
                Tab("Home", systemImage: "house", value: AppTab.home) {
                    NavigationStack(path: router.path(.home)) {
                        HomeView().withRoutes()
                    }
                }
                Tab("Archive", systemImage: "books.vertical", value: AppTab.archive) {
                    NavigationStack(path: router.path(.archive)) {
                        Upcoming(title: "Archive", note: "Every issue, by year, with search and filters. It comes in the next test build.").withRoutes()
                    }
                }
                Tab("Saved", systemImage: "bookmark", value: AppTab.saved) {
                    NavigationStack(path: router.path(.saved)) {
                        Upcoming(title: "Saved", note: "Your saved issues, articles and quotes. It comes in the next test build.").withRoutes()
                    }
                }
                Tab("Profile", systemImage: "person.crop.circle", value: AppTab.profile) {
                    NavigationStack(path: router.path(.profile)) {
                        Upcoming(title: "Profile", note: "Your reading, gems and settings. It comes in a later test build.").withRoutes()
                    }
                }
            }
            .tint(Color.soiAccent)
            .tabBarMinimizeBehavior(.onScrollDown)
            .modifier(ListeningAccessory(zoom: playerZoom))
            .fullScreenCover(isPresented: Binding(get: { engine.playerOpen }, set: { engine.playerOpen = $0 })) {
                FullPlayer()
                    .navigationTransition(.zoom(sourceID: "player", in: playerZoom))
            }

            if router.menuOpen {
                MenuView()
                    .transition(reduceMotion ? .opacity : .identity)
                    .zIndex(2)
            }
        }
        .overlay(alignment: .bottom) {
            if let t = router.toast {
                ToastView(text: t)
                    .padding(.bottom, 96)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(3)
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .soiSmooth, value: router.menuOpen)
        .background(Color.soiBackground)
    }
}

extension View {
    /// what each route opens; screens of later phases say plainly that they are coming
    func withRoutes() -> some View {
        navigationDestination(for: Route.self) { r in
            switch r {
            case let .issue(slug, article, at, tab): IssueView(slug: slug, article: article, at: at, tab: tab).id(slug)
            case .quotes: Upcoming(title: "Quotes")
            case .gems: Upcoming(title: "Gems")
            case .quiz: Upcoming(title: "Quiz", note: "The quiz and its gems come in a later test build.")
            case .topics(let t): Upcoming(title: t ?? "Topics")
            case .search: Upcoming(title: "Search")
            case .about(let part): Upcoming(title: part == "founder" ? "Our founder" : part == "team" ? "The SOI team" : "About Spirit of Islam")
            case .contact: Upcoming(title: "Contact us")
            case .signIn: Upcoming(title: "Sign in", note: "Sign in with Apple comes in a later test build.")
            case .welcome: Upcoming(title: "Welcome tour")
            case .video: Upcoming(title: "How to use SOI")
            case .designer: Upcoming(title: "Md Abullais")
            case .pdf(_, let title): Upcoming(title: title)
            }
        }
    }
}
