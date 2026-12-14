import SwiftUI
import AuthenticationServices
import StoreKit

/// The Profile tab: who you are, your gems, shortcuts, your reading and the settings list.
struct ProfileView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.requestReview) private var requestReview
    @State private var signIn = false
    @State private var textSize = false
    @State private var askLogOut = false
    @State private var askDelete = false
    @State private var solid = false
    private let photo = PhotoPicker().path("profile")

    var body: some View {
        let acc = store.account
        ScrollView {
            VStack(spacing: 0) {
                hero(acc)
                VStack(spacing: 12) {
                    Capsule().fill(Color.soiLine).frame(width: 40, height: 4).padding(.top, 10)
                    RankCard()
                    Tiles()
                    Dashboard()
                    SettingsGroup(title: "Reading") {
                        Row(icon: "textformat.size", title: "Article text size") { textSize = true }
                        Row(icon: "internaldrive", title: "Downloads & storage") { router.go(.downloads) }
                    }
                    SettingsGroup(title: "Spirit of Islam") {
                        Row(icon: "info.circle", title: "About Spirit of Islam") { router.go(.about()) }
                        Row(icon: "questionmark.circle", title: "How to use SOI") { router.go(.video("guide-1-read-along")) }
                        Row(icon: "star", title: "Rate the app") { requestReview() }
                        Row(icon: "pencil.and.outline", title: "Design & development · Md Abullais") { router.go(.designer) }
                    }
                    if acc != nil {
                        SettingsGroup(title: "Account") {
                            Row(icon: "rectangle.portrait.and.arrow.right", title: "Log out", danger: true) { askLogOut = true }
                            Row(icon: "xmark.circle", title: "Delete my account") { askDelete = true }
                        }
                    }
                    Text("Spirit of Islam app · version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
                        .font(.jakarta(12.5, relativeTo: .caption))
                        .foregroundStyle(Color.soiMuted)
                        .padding(.top, 12)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .background(Color.soiBackground, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
                .offset(y: -18)
            }
        }
        .background(Color.soiBackground)
        .ignoresSafeArea(edges: .top)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 280 } action: { _, v in solid = v }
        .navigationTitle(solid ? "Profile" : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(solid ? .visible : .hidden, for: .navigationBar)
        .sheet(isPresented: $signIn) { SignInSheet() }
        .sheet(isPresented: $textSize) { TextSizeSheet().presentationDetents([.height(360)]) }
        .confirmationDialog("Log out?", isPresented: $askLogOut, titleVisibility: .visible) {
            Button("Log out", role: .destructive) {
                store.setAccount(nil)
                router.say("You are logged out")
            }
        } message: {
            Text("Everything you read stays on this phone. Sign in again at any time.")
        }
        .confirmationDialog("Delete your account?", isPresented: $askDelete, titleVisibility: .visible) {
            Button("Delete account", role: .destructive) {
                store.setAccount(nil)
                router.say("Your account has been deleted")
            }
        } message: {
            Text("Your account, name and email are removed for good. What you read stays on this phone. This cannot be undone.")
        }
    }

    private func hero(_ acc: Account?) -> some View {
        let signed = acc != nil
        let first = acc?.name.split(separator: " ").first.map(String.init) ?? ""
        return ZStack {
            Photo(photo, maxPixel: 1200)
                .overlay(LinearGradient(colors: [Color.soiTealDeep.opacity(0.4), Color.soiTealDeep.opacity(0.7), Color.soiTealDeep.opacity(0.9)], startPoint: .top, endPoint: .bottom))
                .visualEffect { c, g in c.offset(y: max(0, -g.frame(in: .scrollView).minY) * 0.5) }
            VStack(spacing: 10) {
                AccountAvatar(name: signed ? (acc?.name ?? "") : "", size: 84)
                Text(first.isEmpty ? "Your profile" : "Hi \(first)")
                    .font(.cita(30, relativeTo: .largeTitle))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                Text(!signed ? "Sign in to keep your progress, saved articles and gems safe."
                     : [acc?.since.map { "Reading since \($0.formatted(.dateTime.month(.wide).year()))" }, acc?.email].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.jakarta(14, relativeTo: .subheadline))
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                if !signed {
                    Button { signIn = true } label: {
                        Text("Sign in")
                            .font(.jakarta(15, .bold, relativeTo: .body))
                            .foregroundStyle(Color.soiTealDeep)
                            .padding(.horizontal, 26).frame(minHeight: 44)
                            .background(Color.soiGold, in: .capsule)
                    }
                    .buttonStyle(.press)
                    .padding(.top, 6)
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 60)
            .padding(.bottom, 40)
        }
        .frame(minHeight: 340)
        .clipped()
        .environment(\.colorScheme, .dark)
    }
}

// MARK: pieces of the profile

/// a round picture with the first letter of the name, or a person when signed out
struct AccountAvatar: View {
    let name: String
    var size: CGFloat = 40

    var body: some View {
        Circle()
            .fill(Color.soiGold)
            .overlay {
                if let c = name.first {
                    Text(String(c).uppercased()).font(.cita(size * 0.42, bold: true)).foregroundStyle(Color.soiTealDeep)
                } else {
                    Image(systemName: "person.fill").font(.system(size: size * 0.42)).foregroundStyle(Color.soiTealDeep)
                }
            }
            .overlay(Circle().strokeBorder(.white.opacity(0.85), lineWidth: 4))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// gems and the leaderboard
private struct RankCard: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.go(.gems) } label: {
            HStack(spacing: 12) {
                Image(systemName: "diamond")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.soiGold)
                    .frame(width: 42, height: 42)
                    .background(.white.opacity(0.1), in: .rect(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(store.gems.formatted()) gems")
                        .font(.cita(19, relativeTo: .headline)).foregroundStyle(.white)
                        .contentTransition(.numericText())
                    Text(store.gems == 0 ? "Earn them in each issue’s quiz" : "Earned in quizzes on this phone")
                        .font(.jakarta(12.5, .semibold, relativeTo: .caption)).foregroundStyle(Color.soiCream.opacity(0.85))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("Leaderboard ›")
                    .font(.jakarta(13, .bold, relativeTo: .footnote)).foregroundStyle(Color.soiGold)
            }
            .padding(.vertical, 12).padding(.leading, 14).padding(.trailing, 16)
            .background(Color.soiTeal, in: .rect(cornerRadius: 18))
        }
        .buttonStyle(.press)
        .accessibilityLabel("\(store.gems) gems. Leaderboard")
    }
}

private struct Tiles: View {
    @Environment(Router.self) private var router

    var body: some View {
        HStack(spacing: 8) {
            tile("Saved", "bookmark") { router.show(.saved) }
            tile("Downloads", "arrow.down.circle") { router.go(.downloads) }
            tile("Quotes", "quote.opening") { router.go(.quotes()) }
            tile("Gems", "diamond") { router.go(.gems) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func tile(_ t: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.soiInk)
                    .frame(width: 36, height: 36)
                    .background(Color.soiBackground, in: .rect(cornerRadius: 10))
                Text(t)
                    .font(.jakarta(12.5, .bold, relativeTo: .caption))
                    .foregroundStyle(Color.soiInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.vertical, 10).padding(.horizontal, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .frame(minHeight: 82)
            .background(Color.soiCard, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.soiLine))
        }
        .buttonStyle(.press)
    }
}

/// "My reading": streak, articles finished, quizzes and the last 14 days, from this phone
private struct Dashboard: View {
    @Environment(Store.self) private var store

    var body: some View {
        let days = store.lastTwoWeeks
        let quizzes = store.quizBests.count
        VStack(alignment: .leading, spacing: 12) {
            Text("My reading").font(.cita(21, relativeTo: .title3)).foregroundStyle(Color.soiInk)
                .accessibilityAddTraits(.isHeader)
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                GridRow {
                    stat("\(store.streak)", "day streak", main: true)
                    stat("\(store.finishedCount)", store.finishedCount == 1 ? "article finished" : "articles finished")
                }
                GridRow {
                    stat("\(quizzes)", quizzes == 1 ? "quiz taken" : "quizzes taken")
                    stat("\(store.gems.formatted())", "gems")
                }
            }
            Text("LAST 14 DAYS")
                .font(.jakarta(11, .heavy, relativeTo: .caption2)).tracking(1)
                .foregroundStyle(Color.soiMuted)
                .padding(.top, 2)
            HStack(spacing: 4) {
                ForEach(days.indices, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 5)
                        .fill(days[i] ? Color.soiAccent : Color.soiTrack)
                        .aspectRatio(1, contentMode: .fit)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Reading calendar: \(days.filter { $0 }.count) of the last 14 days")
            Text("Worked out from what you read on this phone.")
                .font(.jakarta(12.5, relativeTo: .caption))
                .foregroundStyle(Color.soiMuted)
        }
        .padding(16)
        .background(Color.soiCard, in: .rect(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.soiLine))
    }

    private func stat(_ big: String, _ small: String, main: Bool = false) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .lastTextBaseline, spacing: 7) { statText(big, small, main: main) }
            VStack(alignment: .leading, spacing: 2) { statText(big, small, main: main) }
        }
        .padding(.vertical, 14).padding(.leading, 14).padding(.trailing, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(main ? Color.soiTeal : Color.soiBackground, in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func statText(_ big: String, _ small: String, main: Bool) -> some View {
        Text(big).font(.cita(22, relativeTo: .title2)).foregroundStyle(main ? .white : Color.soiInk)
        Text(small).font(.jakarta(11.5, .semibold, relativeTo: .caption)).foregroundStyle(main ? Color.soiGold : Color.soiMuted)
    }
}

private struct SettingsGroup<Rows: View>: View {
    let title: String
    @ViewBuilder var rows: Rows

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.jakarta(12, .heavy, relativeTo: .caption)).tracking(1.1)
                .foregroundStyle(Color.soiKicker)
                .padding(.horizontal, 4)
                .padding(.top, 12)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                Divided { rows }
            }
            .background(Color.soiCard, in: .rect(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.soiLine))
        }
    }
}

/// puts a thin line between the rows of a group
private struct Divided<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        Group(subviews: content) { rows in
            ForEach(rows.indices, id: \.self) { i in
                if i > rows.startIndex { Divider().overlay(Color.soiLine).padding(.horizontal, 14) }
                rows[i]
            }
        }
    }
}

private struct Row: View {
    let icon: String
    let title: String
    var danger = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .frame(width: 24)
                    .foregroundStyle(danger ? Color.soiCrimson : Color.soiInk)
                Text(title)
                    .font(.jakarta(14.5, .bold, relativeTo: .body))
                    .foregroundStyle(danger ? Color.soiCrimson : Color.soiInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.soiMuted)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 56)
            .contentShape(.rect)
        }
        .buttonStyle(.press(0.99))
    }
}

/// Article text size: four steps on top of the phone's own text size, with a sample line.
struct TextSizeSheet: View {
    @Environment(Store.self) private var store
    private let steps: [(Double, String)] = [(0.9, "Small"), (1.0, "Normal"), (1.15, "Large"), (1.3, "Larger")]

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 14) {
            Text("Article text size").font(.cita(24, relativeTo: .title2)).foregroundStyle(Color.soiInk)
                .padding(.top, 24)
            Text("Patience is not weakness: it is the wisdom to wait for the right moment.")
                .font(.cita(17 * store.readerSize, relativeTo: .body))
                .foregroundStyle(Color.soiText)
                .lineSpacing(6)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.soiCard, in: .rect(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.soiLine))
                .animation(.soiSnappy, value: store.readerSize)
            Picker("Text size", selection: $store.readerSize) {
                ForEach(Indexed.list(steps)) { Text($0.value.1).tag($0.value.0) }
            }
            .pickerStyle(.segmented)
            Text("This changes the text of articles. The phone’s own text size still applies.")
                .font(.jakarta(12.5, relativeTo: .caption))
                .foregroundStyle(Color.soiMuted)
        }
        .padding(.horizontal, 22)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.soiBackground)
        .sensoryFeedback(.selection, trigger: store.readerSize)
    }
}

/// The sign-in sheet: Sign in with Apple.
struct SignInSheet: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 14) {
            Image("Pigeon").resizable().scaledToFit().frame(height: 54).padding(.top, 30)
                .accessibilityHidden(true)
            Text("Keep your reading safe")
                .font(.cita(26, relativeTo: .title))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text("Sign in to keep your progress, saved articles and gems with your Apple Account.")
                .font(.jakarta(14, relativeTo: .subheadline))
                .foregroundStyle(Color.soiCream.opacity(0.85))
                .multilineTextAlignment(.center)
            SignInWithAppleButton(.continue) { req in
                req.requestedScopes = [.fullName, .email]
            } onCompletion: { result in
                finish(result)
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 50)
            .clipShape(.capsule)
            .padding(.top, 10)
            Text("We only use your name and email to keep your reading safe. You can delete your account at any time in Profile.")
                .font(.jakarta(12.5, relativeTo: .caption))
                .foregroundStyle(Color.soiCream.opacity(0.6))
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.soiTealDark)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func finish(_ result: Result<ASAuthorization, any Error>) {
        switch result {
        case .success(let auth):
            guard let c = auth.credential as? ASAuthorizationAppleIDCredential else { return }
            // Apple gives the name and email only the first time; keep what we had before
            let old = store.account
            let name = [c.fullName?.givenName, c.fullName?.familyName].compactMap { $0 }.joined(separator: " ")
            store.setAccount(Account(name: name.isEmpty ? (old?.name ?? "") : name,
                                     email: c.email ?? old?.email ?? "",
                                     photo: nil,
                                     since: old?.since ?? Clock.now,
                                     appleID: c.user))
            let first = store.account?.name.split(separator: " ").first.map(String.init) ?? ""
            router.say(first.isEmpty ? "Signed in. Welcome" : "Signed in. Welcome, \(first)")
            dismiss()
        case .failure(let e):
            if (e as? ASAuthorizationError)?.code != .canceled { router.say("Could not sign in. Please try again") }
        }
    }
}
