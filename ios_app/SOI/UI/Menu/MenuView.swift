import SwiftUI

/// The menu (design B): slides in from the left over a dark wash. A clear gap under the status bar, the close
/// button in the corner, the pigeon logo centred with "Read · Listen · Reflect", then the sign-in card,
/// Read · You · Spirit of Islam and the design credit. Swipe left or tap outside to close.
struct MenuView: View {
    @Environment(Router.self) private var router
    @Environment(Store.self) private var store
    @Environment(ContentStore.self) private var content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var drag: CGFloat = 0
    @AccessibilityFocusState private var focusClose: Bool

    private let photos = PhotoPicker()

    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width * 0.86, 360)
            let offset = shown ? min(0, drag) : -w - 20
            ZStack(alignment: .leading) {
                Color(hex: 0x0C1C23).opacity(shown ? 0.5 * Double(1 + max(-1, drag / w)) : 0)
                    .ignoresSafeArea()
                    .onTapGesture { close() }
                    .accessibilityLabel("Close menu")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { close() }

                drawer(top: geo.safeAreaInsets.top, bottom: geo.safeAreaInsets.bottom)
                    .frame(width: w)
                    .frame(maxHeight: .infinity)
                    .background(Color.soiTealDark)
                    .ignoresSafeArea()
                    .offset(x: reduceMotion ? 0 : offset)
                    .opacity(reduceMotion && !shown ? 0 : 1)
                    .shadow(color: .black.opacity(0.3), radius: 24, x: 8)
                    .gesture(
                        DragGesture(minimumDistance: 12)
                            .onChanged { drag = min(0, $0.translation.width) }
                            .onEnded { v in
                                if v.predictedEndTranslation.width < -w * 0.35 { close() } else { withAnimation(.soiSnappy) { drag = 0 } }
                            }
                    )
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape) { close() }
            }
        }
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.38, dampingFraction: 0.9)) { shown = true }
            focusClose = true
        }
    }

    private func close() {
        withAnimation(reduceMotion ? .easeIn(duration: 0.18) : .spring(response: 0.3, dampingFraction: 1)) {
            shown = false
            drag = 0
        } completion: {
            router.menuOpen = false
        }
    }

    private func go(_ r: Route) { close(); router.go(r) }
    private func tab(_ t: AppTab) { close(); router.show(t) }

    @ViewBuilder
    private func drawer(top: CGFloat, bottom: CGFloat) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                head(top: top)
                VStack(alignment: .leading, spacing: 0) {
                    signInCard.padding(.top, 20).padding(.bottom, 8)
                    group("Read", [
                        ("Latest issue", { if let l = content.latest { go(.issue(slug: l.slug)) } else { tab(.archive) } }),
                        ("Archive · every issue", { tab(.archive) }),
                        ("Quotes", { go(.quotes()) }),
                        ("Search", { go(.search) }),
                    ])
                    group("You", [
                        ("Saved", { tab(.saved) }),
                        ("Gems", { go(.gems) }),
                        ("Your profile & progress", { tab(.profile) }),
                        ("Welcome tour", { go(.welcome) }),
                    ])
                    group("Spirit of Islam", [
                        ("About Spirit of Islam", { go(.about()) }),
                        ("Our founder", { go(.about("founder")) }),
                        ("The SOI team", { go(.about("team")) }),
                        ("Contact us", { go(.contact()) }),
                    ], line: false)
                    Button { go(.designer) } label: {
                        VStack(spacing: 3) {
                            Text("App designed & developed by").font(.jakarta(12.5, relativeTo: .footnote)).foregroundStyle(Color.soiCream.opacity(0.6))
                            Text("Md Abullais").font(.jakarta(13.5, .bold, relativeTo: .footnote)).foregroundStyle(Color.soiCream.opacity(0.85))
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                    }
                    .buttonStyle(.press)
                    .padding(.top, 22)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, bottom + 24)
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
    }

    private func head(top: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button { close() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.soiCream)
                        .frame(width: 38, height: 38)
                        .overlay(Circle().strokeBorder(Color.soiCream.opacity(0.25)))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.press(0.92))
                .accessibilityLabel("Close menu")
                .accessibilityFocused($focusClose)
            }
            SOILogo(height: 58).padding(.top, 2)
            Text("Read · Listen · Reflect")
                .kicker(10.5, color: .soiGold, spacing: 0.22)
                .padding(.top, 12)
            Rectangle().fill(Color.soiCream.opacity(0.15)).frame(height: 1).padding(.top, 22).padding(.trailing, 8)
        }
        .padding(.top, top + 10)
        .padding(.leading, 22)
        .padding(.trailing, 14)
    }

    @ViewBuilder
    private var signInCard: some View {
        if let acc = store.account {
            Button { tab(.profile) } label: {
                HStack(spacing: 12) {
                    Circle().fill(Color.soiGold).frame(width: 48, height: 48)
                        .overlay(Text(String(acc.name.prefix(1))).font(.cita(22, bold: true)).foregroundStyle(Color.soiTealDeep))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(acc.name).font(.cita(19)).foregroundStyle(.white).lineLimit(1)
                        Text(acc.email).font(.jakarta(12.5)).foregroundStyle(Color.soiCream.opacity(0.75)).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.soiGold)
                }
                .padding(14)
                .background(Color.white.opacity(0.07), in: .rect(cornerRadius: 20))
            }
            .buttonStyle(.press)
            .accessibilityLabel("Your profile, \(acc.name)")
        } else {
            Button { go(.signIn) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Your SOI, on every device").font(.cita(21, relativeTo: .title3)).foregroundStyle(.white)
                    Text("Sign in to keep your reading progress, saved articles, quotes and gems safe.")
                        .font(.jakarta(13, relativeTo: .subheadline))
                        .lineSpacing(3)
                        .foregroundStyle(Color.soiCream.opacity(0.9))
                        .padding(.top, 8)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Sign in")
                        .font(.jakarta(14, .bold, relativeTo: .subheadline))
                        .foregroundStyle(Color.soiTealDeep)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 40)
                        .background(Color.soiGold, in: .capsule)
                        .padding(.top, 14)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(EdgeInsets(top: 20, leading: 18, bottom: 18, trailing: 18))
                .background {
                    Photo(photos.path("menu-sign", small: true), maxPixel: 700)
                        .overlay(LinearGradient(colors: [Color.soiTealDark.opacity(0.9), Color.soiTealDark.opacity(0.6)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                .clipShape(.rect(cornerRadius: 22))
            }
            .buttonStyle(.press)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Your SOI, on every device. Sign in to keep your reading progress, saved articles, quotes and gems safe.")
            .accessibilityHint("Opens sign in")
        }
    }

    private func group(_ title: String, _ links: [(String, () -> Void)], line: Bool = true) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).kicker(12, color: .soiGold, spacing: 0.14)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 6)
            ForEach(links.indices, id: \.self) { i in
                Button(action: links[i].1) {
                    Text(links[i].0)
                        .font(.jakarta(17, relativeTo: .body))
                        .foregroundStyle(Color.soiCream)
                        .frame(maxWidth: .infinity, minHeight: 43, alignment: .leading)
                }
                .buttonStyle(.press(0.98))
            }
        }
        .padding(.top, 18)
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) {
            if line { Rectangle().fill(Color.soiCream.opacity(0.15)).frame(height: 1) }
        }
    }
}
