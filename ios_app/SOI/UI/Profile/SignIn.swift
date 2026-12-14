import AuthenticationServices
import SwiftUI

/// The three ways to sign in, for dark backgrounds: Apple, Google and email.
/// Used by the sign-in sheet and the last page of the welcome tour.
struct SignInButtons: View {
    var onDone: () -> Void
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.webAuthenticationSession) private var webAuth
    @State private var busy = false
    @State private var email = false

    var body: some View {
        VStack(spacing: 12) {
            SignInWithAppleButton(.continue) { $0.requestedScopes = [.fullName, .email] } onCompletion: { r in
                if AppleSignIn.finish(r, store: store, router: router) { onDone() }
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 50)
            .clipShape(.capsule)

            Button { Task { await google() } } label: {
                HStack(spacing: 10) {
                    Image("GoogleG").resizable().scaledToFit().frame(width: 18, height: 18).accessibilityHidden(true)
                    Text("Continue with Google")
                }
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Color(hex: 0x1B1B1B))
                .opacity(busy ? 0 : 1)
                .overlay { if busy { ProgressView().tint(Color.soiTeal) } }
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(.white, in: .capsule)
            }
            .buttonStyle(.press(0.97))
            .disabled(busy)

            Button { email = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "envelope.fill").font(.system(size: 16, weight: .semibold)).accessibilityHidden(true)
                    Text("Continue with email")
                }
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(.white.opacity(0.1), in: .capsule)
                .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 1.2))
            }
            .buttonStyle(.press(0.97))
            .disabled(busy)
        }
        .sheet(isPresented: $email) {
            EmailSignInView {
                email = false
                onDone()
            }
        }
    }

    private func google() async {
        busy = true
        let msg = await SOIAuth.google(webAuth, store: store)
        busy = false
        switch msg {
        case nil:
            let first = store.account?.name.split(separator: " ").first.map(String.init) ?? ""
            router.say(first.isEmpty ? "Signed in. Welcome" : "Signed in. Welcome, \(first)")
            onDone()
        case let m? where !m.isEmpty:
            router.say(m)
        default:
            break
        }
    }
}

/// Sign in with email: sign in, make an account, or get a link to set a new password.
struct EmailSignInView: View {
    var onDone: () -> Void
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var create = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var hide = true
    @State private var busy = false
    @State private var error: String?
    @FocusState private var field: Field?

    private enum Field: Hashable { case name, email, password }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(create ? "Create your account" : "Sign in with email")
                        .font(.cita(30, relativeTo: .largeTitle))
                        .foregroundStyle(Color.soiInk)
                        .accessibilityAddTraits(.isHeader)
                    Text(create ? "Keep your reading, saved articles and gems safe on every device."
                                : "Welcome back. Pick up where you left off.")
                        .font(.jakarta(14.5, relativeTo: .subheadline))
                        .foregroundStyle(Color.soiMuted)
                        .padding(.top, 8)

                    VStack(spacing: 12) {
                        if create {
                            box(.name) {
                                TextField("Your name", text: $name)
                                    .textContentType(.name)
                                    .textInputAutocapitalization(.words)
                                    .submitLabel(.next)
                                    .onSubmit { field = .email }
                            }
                        }
                        box(.email) {
                            TextField("Email", text: $email)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .submitLabel(.next)
                                .onSubmit { field = .password }
                        }
                        box(.password) {
                            HStack {
                                Group {
                                    if hide {
                                        SecureField(create ? "Choose a password (6 or more characters)" : "Password", text: $password)
                                    } else {
                                        TextField(create ? "Choose a password (6 or more characters)" : "Password", text: $password)
                                            .textInputAutocapitalization(.never)
                                            .autocorrectionDisabled()
                                    }
                                }
                                .textContentType(create ? .newPassword : .password)
                                .submitLabel(.go)
                                .onSubmit { Task { await go() } }
                                Button(hide ? "Show" : "Hide") { hide.toggle() }
                                    .font(.jakarta(12.5, .bold, relativeTo: .caption))
                                    .foregroundStyle(Color.soiAccent)
                                    .accessibilityLabel(hide ? "Show password" : "Hide password")
                            }
                        }
                    }
                    .padding(.top, 24)

                    if !create {
                        Button("Forgotten password?") { Task { await reset() } }
                            .font(.jakarta(13.5, .bold, relativeTo: .footnote))
                            .foregroundStyle(Color.soiAccent)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .trailing)
                            .disabled(busy)
                    }

                    if let error {
                        Text(error)
                            .font(.jakarta(13.5, .semibold, relativeTo: .footnote))
                            .foregroundStyle(Color(hex: 0x9B1C33))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color(hex: 0xFCEBEE), in: .rect(cornerRadius: 12))
                            .padding(.top, 8)
                            .transition(.opacity)
                    }

                    Button { Task { await go() } } label: {
                        ZStack {
                            if busy { ProgressView().tint(.white) }
                            else { Text(create ? "Create account" : "Sign in") }
                        }
                        .font(.jakarta(15.5, .bold, relativeTo: .body))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Color.soiTeal, in: .capsule)
                    }
                    .buttonStyle(.press(0.97))
                    .disabled(busy)
                    .padding(.top, 18)

                    Button(create ? "I already have an account – sign in" : "New here? Create an account") {
                        withAnimation(.soiSnappy) { create.toggle(); error = nil }
                    }
                    .font(.jakarta(14, .bold, relativeTo: .subheadline))
                    .foregroundStyle(Color.soiInk)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.top, 10)
                    .disabled(busy)
                }
                .padding(22)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.soiBackground)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .onChange(of: error) { _, e in
            if let e { AccessibilityNotification.Announcement(e).post() }
        }
    }

    private func box<C: View>(_ f: Field, @ViewBuilder _ content: () -> C) -> some View {
        content()
            .focused($field, equals: f)
            .font(.jakarta(15.5, relativeTo: .body))
            .foregroundStyle(Color.soiInk)
            .padding(.horizontal, 16)
            .frame(minHeight: 54)
            .background(Color.soiCard, in: .rect(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(field == f ? Color.soiTeal : Color.soiLine, lineWidth: field == f ? 1.6 : 1))
    }

    private var emailLooksRight: Bool {
        let e = email.trimmed
        guard !e.contains(" "), let at = e.firstIndex(of: "@") else { return false }
        let domain = e[e.index(after: at)...]
        return at > e.startIndex && domain.contains(".") && !domain.hasSuffix(".") && !domain.contains("@")
    }

    private func go() async {
        guard emailLooksRight else { withAnimation { error = "Please type a valid email address" }; return }
        guard password.count >= 6 else { withAnimation { error = "At least 6 characters, please" }; return }
        field = nil
        busy = true
        error = nil
        let msg = create
            ? await SOIAuth.emailCreate(name: name, email: email, password: password, store: store)
            : await SOIAuth.emailSignIn(email, password, store: store)
        busy = false
        if let msg { withAnimation { error = msg }; return }
        router.say(create ? "Your account is ready. Welcome!" : "Signed in. Welcome back")
        onDone()
    }

    private func reset() async {
        guard emailLooksRight else {
            withAnimation { error = "Type your email above, then tap “Forgotten password?” again." }
            return
        }
        busy = true
        let msg = await SOIAuth.resetPassword(email)
        busy = false
        withAnimation { error = msg }
        if msg == nil { router.say("We have sent a link to \(email.trimmed) to set a new password") }
    }
}
