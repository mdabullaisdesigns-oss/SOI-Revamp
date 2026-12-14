import AuthenticationServices
import CryptoKit
import Foundation
import Security
import SwiftUI

/// Google and email sign-in with Firebase, the same accounts as the Android app and the website.
///
/// The Firebase settings come from GoogleService-Info.plist, which the GitHub workflow writes from the
/// GOOGLE_SERVICE_INFO_PLIST secret, so nothing about the project is kept in the repository. A build without it still
/// runs, and the Google and email buttons say that sign-in is not set up yet. The app talks to Firebase's own sign-in
/// service directly (no extra libraries): Google's page opens in a secure sheet, and only the refresh token is kept,
/// in the Keychain.
struct FirebaseSettings: Sendable {
    let apiKey: String
    let clientID: String?
    let reversedClientID: String?

    static let current: FirebaseSettings? = {
        guard let url = Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist"),
              let d = NSDictionary(contentsOf: url) as? [String: Any],
              let key = d["API_KEY"] as? String, !key.isEmpty else { return nil }
        let cid = (d["CLIENT_ID"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let rev = (d["REVERSED_CLIENT_ID"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        return FirebaseSettings(apiKey: key, clientID: cid, reversedClientID: rev)
    }()
}

/// What Firebase answers after a sign-in.
private struct FirebaseReply: Decodable, Sendable {
    var idToken: String?
    var refreshToken: String?
    var localId: String?
    var email: String?
    var displayName: String?
    var fullName: String?
    var photoUrl: String?
    // securetoken.googleapis.com spells these differently
    var id_token: String?
    var refresh_token: String?
}

private struct AuthFailure: Error, Sendable { let code: String }

/// Calls to Firebase Authentication and Google's sign-in, off the main thread.
private enum FirebaseREST {
    static func post(_ url: String, json: Data) async throws -> FirebaseReply {
        try await send(url, body: json, type: "application/json")
    }

    static func form(_ url: String, _ fields: [(String, String)]) async throws -> Data {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        let body = fields.map { "\($0.0)=\($0.1.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")" }.joined(separator: "&")
        var req = URLRequest(url: URL(string: url)!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Data(body.utf8)
        let (data, response) = try await URLSession.shared.data(for: req)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw AuthFailure(code: "GOOGLE_TOKEN") }
        return data
    }

    static func send(_ url: String, body: Data, type: String) async throws -> FirebaseReply {
        var req = URLRequest(url: URL(string: url)!)
        req.httpMethod = "POST"
        req.setValue(type, forHTTPHeaderField: "Content-Type")
        // the key may be limited to this app; Firebase checks this header
        if let id = Bundle.main.bundleIdentifier { req.setValue(id, forHTTPHeaderField: "X-Ios-Bundle-Identifier") }
        req.httpBody = body
        req.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: req)
        if (response as? HTTPURLResponse)?.statusCode == 200 {
            return try JSONDecoder().decode(FirebaseReply.self, from: data)
        }
        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        let err = obj?["error"] as? [String: Any]
        let message = (err?["message"] as? String) ?? (err?["status"] as? String) ?? "UNKNOWN"
        throw AuthFailure(code: String(message.split(separator: " ").first ?? "UNKNOWN"))
    }
}

/// The refresh token, kept in the Keychain on this device only.
private enum TokenKeychain {
    static let service = "in.co.spiritofislam.app.firebase"
    static func save(_ token: String) {
        clear()
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                                kSecAttrAccount as String: "refresh", kSecValueData as String: Data(token.utf8),
                                kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        SecItemAdd(q as CFDictionary, nil)
    }
    static func load() -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                                kSecAttrAccount as String: "refresh", kSecReturnData as String: true]
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    static func clear() {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service]
        SecItemDelete(q as CFDictionary)
    }
}

/// Sign-in for the whole app. Each call returns nil once signed in, "" when the reader stopped it, or a message to show.
@MainActor
enum SOIAuth {
    static let notSetUp = "Sign-in is not set up in this build yet."
    static var settings: FirebaseSettings? { FirebaseSettings.current }

    private static func url(_ method: String, _ key: String) -> String {
        "https://identitytoolkit.googleapis.com/v1/accounts:\(method)?key=\(key)"
    }

    private static func json(_ d: [String: Any]) -> Data {
        (try? JSONSerialization.data(withJSONObject: d)) ?? Data()
    }

    // MARK: email

    static func emailSignIn(_ email: String, _ password: String, store: Store) async -> String? {
        guard let s = settings else { return notSetUp }
        return await run {
            let r = try await FirebaseREST.post(url("signInWithPassword", s.apiKey),
                                                json: json(["email": email.trimmed, "password": password, "returnSecureToken": true]))
            finish(r, provider: "email", store: store)
        }
    }

    static func emailCreate(name: String, email: String, password: String, store: Store) async -> String? {
        guard let s = settings else { return notSetUp }
        return await run {
            var r = try await FirebaseREST.post(url("signUp", s.apiKey),
                                                json: json(["email": email.trimmed, "password": password, "returnSecureToken": true]))
            if !name.trimmed.isEmpty, let token = r.idToken {
                let u = try await FirebaseREST.post(url("update", s.apiKey),
                                                    json: json(["idToken": token, "displayName": name.trimmed, "returnSecureToken": true]))
                r.displayName = name.trimmed
                if let t = u.idToken { r.idToken = t }
                if let t = u.refreshToken { r.refreshToken = t }
            }
            finish(r, provider: "email", store: store)
        }
    }

    static func resetPassword(_ email: String) async -> String? {
        guard let s = settings else { return notSetUp }
        return await run {
            _ = try await FirebaseREST.post(url("sendOobCode", s.apiKey),
                                            json: json(["requestType": "PASSWORD_RESET", "email": email.trimmed]))
        }
    }

    // MARK: Google

    /// Google's sign-in page in a secure sheet (with PKCE), then the Google token is swapped for a Firebase account.
    static func google(_ session: WebAuthenticationSession, store: Store) async -> String? {
        guard let s = settings, let clientID = s.clientID, let scheme = s.reversedClientID else { return notSetUp }
        let verifier = randomString(64)
        let challenge = Data(SHA256.hash(data: Data(verifier.utf8))).base64URL
        let state = randomString(24)
        let redirect = "\(scheme):/oauth2redirect"
        var c = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        c.queryItems = [
            .init(name: "client_id", value: clientID), .init(name: "redirect_uri", value: redirect),
            .init(name: "response_type", value: "code"), .init(name: "scope", value: "openid email profile"),
            .init(name: "code_challenge", value: challenge), .init(name: "code_challenge_method", value: "S256"),
            .init(name: "state", value: state), .init(name: "prompt", value: "select_account"),
        ]
        guard let page = c.url else { return notSetUp }
        let back: URL
        do {
            back = try await session.authenticate(using: page, callbackURLScheme: scheme)
        } catch {
            if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin { return "" }
            return "Google sign-in did not work. Please try again, or use email."
        }
        let items = URLComponents(url: back, resolvingAgainstBaseURL: false)?.queryItems ?? []
        if items.first(where: { $0.name == "error" })?.value == "access_denied" { return "" }
        guard items.first(where: { $0.name == "state" })?.value == state,
              let code = items.first(where: { $0.name == "code" })?.value else {
            return "Google sign-in did not work. Please try again, or use email."
        }
        return await run {
            let data = try await FirebaseREST.form("https://oauth2.googleapis.com/token", [
                ("client_id", clientID), ("code", code), ("code_verifier", verifier),
                ("grant_type", "authorization_code"), ("redirect_uri", redirect),
            ])
            let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            guard let idToken = obj?["id_token"] as? String else { throw AuthFailure(code: "GOOGLE_TOKEN") }
            let r = try await FirebaseREST.post(url("signInWithIdp", s.apiKey), json: json([
                "postBody": "id_token=\(idToken)&providerId=google.com", "requestUri": "http://localhost",
                "returnSecureToken": true, "returnIdpCredential": true,
            ]))
            finish(r, provider: "google", store: store)
        }
    }

    // MARK: sign out and delete

    static func signOut(store: Store) {
        TokenKeychain.clear()
        store.setAccount(nil)
    }

    /// Deletes the Firebase account too, when there is one. A Sign in with Apple account lives only on this phone.
    static func deleteAccount(store: Store) async -> String? {
        if let p = store.account?.provider, p == "google" || p == "email", let s = settings, let refresh = TokenKeychain.load() {
            let msg = await run {
                let t = try await FirebaseREST.send("https://securetoken.googleapis.com/v1/token?key=\(s.apiKey)",
                                                    body: Data("grant_type=refresh_token&refresh_token=\(refresh)".utf8),
                                                    type: "application/x-www-form-urlencoded")
                guard let id = t.id_token ?? t.idToken else { throw AuthFailure(code: "TOKEN_EXPIRED") }
                _ = try await FirebaseREST.post(url("delete", s.apiKey), json: json(["idToken": id]))
            }
            if let msg { return msg }
        }
        signOut(store: store)
        return nil
    }

    // MARK: helpers

    private static func finish(_ r: FirebaseReply, provider: String, store: Store) {
        if let t = r.refreshToken { TokenKeychain.save(t) }
        let email = r.email ?? ""
        let shown = [r.displayName, r.fullName].compactMap { $0?.trimmed }.first { !$0.isEmpty }
        let old = store.account
        store.setAccount(Account(name: shown ?? String(email.split(separator: "@").first ?? ""),
                                 email: email,
                                 photo: r.photoUrl,
                                 since: old?.email == email ? (old?.since ?? Clock.now) : Clock.now,
                                 appleID: nil,
                                 uid: r.localId,
                                 provider: provider))
    }

    private static func run(_ work: () async throws -> Void) async -> String? {
        do {
            try await work()
            return nil
        } catch let f as AuthFailure {
            return message(f.code)
        } catch let e as URLError where [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost].contains(e.code) {
            return "No internet connection. Please check it and try again."
        } catch {
            return "Something went wrong. Please try again."
        }
    }

    static func message(_ code: String) -> String {
        switch code {
        case "INVALID_EMAIL": "That email address does not look right."
        case "USER_DISABLED": "This account has been turned off."
        case "EMAIL_NOT_FOUND", "INVALID_PASSWORD", "INVALID_LOGIN_CREDENTIALS": "The email or password is not right."
        case "EMAIL_EXISTS": "There is already an account with this email. Try signing in instead."
        case "WEAK_PASSWORD": "Please choose a password of at least 6 characters."
        case "TOO_MANY_ATTEMPTS_TRY_LATER": "Too many tries. Please wait a few minutes and try again."
        case "CREDENTIAL_TOO_OLD_LOGIN_AGAIN", "TOKEN_EXPIRED", "INVALID_REFRESH_TOKEN", "USER_NOT_FOUND":
            "For your safety, please sign in again, then delete the account."
        case "OPERATION_NOT_ALLOWED": "This way of signing in is not switched on yet."
        case "NEED_CONFIRMATION", "FEDERATED_USER_ID_ALREADY_LINKED":
            "This email already signs in another way. Try Google or email instead."
        case "GOOGLE_TOKEN": "Google sign-in did not work. Please try again, or use email."
        case "API", "PERMISSION_DENIED", "INVALID_ARGUMENT", "API_KEY_INVALID", "CONFIGURATION_NOT_FOUND":
            "Sign-in is not set up correctly in this build yet."
        default: "Sign-in did not work (\(code)). Please try again."
        }
    }

    private static func randomString(_ n: Int) -> String {
        let chars = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        var g = SystemRandomNumberGenerator()
        return String((0..<n).map { _ in chars[Int.random(in: 0..<chars.count, using: &g)] })
    }
}

private extension Data {
    var base64URL: String {
        base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
