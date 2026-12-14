import SwiftUI

extension AppTab {
    var title: String {
        switch self {
        case .home: "Home"
        case .archive: "Archive"
        case .saved: "Saved"
        case .profile: "Profile"
        }
    }

    var icon: String {
        switch self {
        case .home: "house"
        case .archive: "books.vertical"
        case .saved: "bookmark"
        case .profile: "person.crop.circle"
        }
    }
}

/// The first screen of each section, shared by the iPhone tabs and the iPad sidebar.
struct TabRoot: View {
    let tab: AppTab

    var body: some View {
        switch tab {
        case .home: HomeView()
        case .archive: ArchiveView()
        case .saved: SavedView()
        case .profile: ProfileView()
        }
    }
}

/// iPad, and any wide window: Apple's split view, with the sections and places in a sidebar on the left
/// and the open section on the right. Each section keeps its own stack, so Back always works.
/// The listening bar floats in glass at the bottom of the reading side.
struct SplitRoot: View {
    var zoom: Namespace.ID
    @Environment(Router.self) private var router
    @Environment(AudioEngine.self) private var engine
    @State private var columns: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            Sidebar()
                .navigationSplitViewColumnWidth(min: 250, ideal: 280, max: 330)
        } detail: {
            NavigationStack(path: router.path(router.tab)) {
                TabRoot(tab: router.tab).withRoutes()
            }
            .id(router.tab)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if engine.track != nil {
                    ListeningBar(zoom: zoom)
                        .frame(height: 58)
                        .glassEffect(.regular.interactive(), in: .capsule)
                        .frame(maxWidth: 560)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.soiSmooth, value: engine.track == nil)
        }
        .navigationSplitViewStyle(.balanced)
        .tint(Color.soiAccent)
    }
}

/// The sidebar: the pigeon logo, the four sections, the places to read and explore, Spirit of Islam,
/// and the design credit, as in the menu on iPhone.
private struct Sidebar: View {
    @Environment(Router.self) private var router
    @Environment(ContentStore.self) private var content

    var body: some View {
        List(selection: Binding<AppTab?>(get: { router.tab }, set: { if let t = $0 { router.show(t) } })) {
            Section {
                VStack(spacing: 10) {
                    SOILogo(height: 40)
                    Text("Read · Listen · Reflect").kicker(9.5, color: .soiGold, spacing: 0.22)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(Color.soiTealDark, in: .rect(cornerRadius: 18))
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 10, trailing: 0))
                .listRowBackground(Color.clear)
                .selectionDisabled()
            }

            Section {
                ForEach(AppTab.allCases, id: \.self) { t in
                    Label(t.title, systemImage: t.icon)
                        .tag(t)
                        .accessibilityIdentifier("sidebar-\(t.title)")
                }
            }

            Section("Read") {
                place("Latest issue", "sparkles") {
                    if let l = content.latest { router.jump(.issue(slug: l.slug)) } else { router.show(.archive) }
                }
                place("Quotes", "quote.opening") { router.jump(.quotes()) }
                place("Topics", "square.grid.2x2") { router.jump(.topics()) }
                place("Search", "magnifyingglass") { router.jump(.search) }
                place("Downloads", "arrow.down.circle") { router.jump(.downloads) }
            }

            Section("You") {
                place("Gems & quiz", "soi.gem") { router.jump(.gems) }
                place("Widgets, Siri & alerts", "apps.iphone") { router.jump(.widgets) }
                place("Welcome tour", "hand.wave") { router.jump(.welcome) }
            }

            Section("Spirit of Islam") {
                place("About Spirit of Islam", "info.circle") { router.jump(.about()) }
                place("Our founder", "person.text.rectangle") { router.jump(.about("founder")) }
                place("The SOI team", "person.3") { router.jump(.about("team")) }
                place("Contact us", "envelope") { router.jump(.contact()) }
            }

            Section {
                Button { router.jump(.designer) } label: {
                    VStack(spacing: 3) {
                        Text("App designed & developed by").font(.jakarta(12, relativeTo: .footnote)).foregroundStyle(Color.soiMuted)
                        Text("Md Abullais").font(.jakarta(13, .bold, relativeTo: .footnote)).foregroundStyle(Color.soiInk)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
            }
        }
        .listStyle(.sidebar)
    }

    private func place(_ title: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label { Text(title) } icon: { SOIGlyph(icon) }
        }
        .foregroundStyle(Color.soiInk)
        .accessibilityIdentifier("sidebar-\(title)")
        .hoverEffect(.highlight)
    }
}
