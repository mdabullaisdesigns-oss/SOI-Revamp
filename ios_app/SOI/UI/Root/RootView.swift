import SwiftUI

/// The four tabs (Home · Archive · Saved · Profile) in Apple's own tab bar, the menu that slides in from
/// the left, and the short messages at the bottom.
struct RootView: View {
    @Environment(Router.self) private var router
    @Environment(ContentStore.self) private var content
    @Environment(AudioEngine.self) private var engine
    @Environment(Store.self) private var store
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
                        ArchiveView().withRoutes()
                    }
                }
                Tab("Saved", systemImage: "bookmark", value: AppTab.saved) {
                    NavigationStack(path: router.path(.saved)) {
                        SavedView().withRoutes()
                    }
                }
                Tab("Profile", systemImage: "person.crop.circle", value: AppTab.profile) {
                    NavigationStack(path: router.path(.profile)) {
                        ProfileView().withRoutes()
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
        // the welcome tour, once, on first launch
        .fullScreenCover(isPresented: Binding(get: { !store.welcomed && !UITest.on }, set: { if !$0 { store.setWelcomed() } })) {
            WelcomeView()
        }
    }
}

extension View {
    /// what each route opens; screens of later phases say plainly that they are coming
    func withRoutes() -> some View {
        navigationDestination(for: Route.self) { r in
            switch r {
            case let .issue(slug, article, at, tab): IssueView(slug: slug, article: article, at: at, tab: tab).id(slug)
            case .quotes(let start): QuotesView(start: start)
            case .gems: GemsView()
            case .quiz(let slug): QuizView(slug: slug)
            case .topics(let t): if let t { TopicView(topic: t) } else { TopicsView() }
            case .search: SearchView()
            case .downloads: DownloadsView()
            case .about(let part): AboutView(part: part)
            case .contact(let topic): ContactView(topic: topic)
            case .signIn: SignInSheet()
            case .welcome: WelcomeView(start: UserDefaults.standard.integer(forKey: "SOI_WELCOME"))
            case .video(let name): VideoView(name: name)
            case .designer: DesignerView()
            case let .pdf(url, title): PDFReader(url: url, title: title)
            case .widgets: WidgetsPage()
            }
        }
    }
}
