import SwiftUI
import WebKit

/// The website's two-step contact form, drawn natively: name, email, topic, message and the security check
/// ("Send me a code"), then the 6-digit code from the email ("Send my message"). It posts to the same
/// /api/contact as the website, with the same fields, so the website's spam checks apply unchanged.
struct ContactForm: View {
    var topic: String?

    static let subjects = [
        "A question about an article",
        "The magazine or a subscription",
        "Audio or the website",
        "Children’s Corner",
        "Feedback or a suggestion",
        "Something else",
    ]

    private enum Stage { case form, code, done }
    private enum Field { case name, email, message, code }

    @State private var name = ""
    @State private var email = ""
    @State private var subject: String?
    @State private var message = ""
    @State private var code = ""
    @State private var stage = Stage.form
    @State private var busy = false
    @State private var out = ""
    @State private var err = false
    @State private var token = ""
    @State private var check = ""
    @State private var resetCheck = 0
    @State private var opened = Date.now
    @FocusState private var focus: Field?
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                switch stage {
                case .form: form.transition(.opacity)
                case .code: codeStep.transition(.opacity)
                case .done: thanks.transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: stage)
            .padding(.horizontal, 18).padding(.vertical, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.soiCard, in: .rect(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.soiLine))

            whyBox.padding(.top, 22)

            Button { if let u = URL(string: "mailto:developer@spiritofislam.co.in") { openURL(u) } } label: {
                Text("Or write to \(Text("developer@spiritofislam.co.in").font(.jakarta(13, .bold)).foregroundStyle(Color.soiAccent))")
                    .font(.jakarta(13, relativeTo: .footnote))
                    .foregroundStyle(Color.soiMuted)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.top, 8)
        }
        .onAppear {
            if subject == nil, let topic, Self.subjects.contains(topic) { subject = topic }
        }
    }

    // MARK: steps

    private var form: some View {
        VStack(alignment: .leading, spacing: 14) {
            labelled("Your name") {
                TextField("", text: $name)
                    .textContentType(.name)
                    .submitLabel(.next)
                    .focused($focus, equals: .name)
                    .onSubmit { focus = .email }
                    .fieldStyle(focus == .name)
                    .onChange(of: name) { if name.count > 120 { name = String(name.prefix(120)) } }
            }
            labelled("Your email") {
                TextField("", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .focused($focus, equals: .email)
                    .onSubmit { focus = .message }
                    .fieldStyle(focus == .email)
            }
            labelled("What is your message about?") {
                Menu {
                    Picker("Topic", selection: $subject) {
                        ForEach(Self.subjects, id: \.self) { Text($0).tag(Optional($0)) }
                    }
                } label: {
                    HStack {
                        Text(subject ?? "Choose a topic")
                            .foregroundStyle(subject == nil ? Color.soiMuted : Color.soiInk)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soiInk)
                    }
                    .font(.jakarta(15, .medium, relativeTo: .body))
                    .fieldStyle(false)
                }
                .accessibilityLabel("What is your message about?")
                .accessibilityValue(subject ?? "Choose a topic")
            }
            labelled("Message") {
                TextField("Write your question or message here (plain text).", text: $message, axis: .vertical)
                    .lineLimit(6, reservesSpace: true)
                    .focused($focus, equals: .message)
                    .fieldStyle(focus == .message)
                    .onChange(of: message) { if message.count > 3000 { message = String(message.prefix(3000)) } }
            }
            Text("\(message.count) / 3000").font(.jakarta(12, relativeTo: .caption)).foregroundStyle(Color.soiMuted)
                .padding(.top, -8)
            TurnstileCheck(reset: resetCheck) { check = $0 }
            mainButton("Send me a code") { Task { await sendCode() } }
            status
        }
    }

    private var codeStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("We have sent a 6-digit code to \(Text(email.trimmingCharacters(in: .whitespaces)).fontWeight(.bold)). Please check your inbox (and the spam folder) and type it here. The code works for 15 minutes.")
                .font(.jakarta(14.5, relativeTo: .body)).foregroundStyle(Color.soiText).lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            labelled("Code from the email") {
                TextField("", text: $code)
                    .textContentType(.oneTimeCode)
                    .keyboardType(.numberPad)
                    .font(.jakarta(20, .bold, relativeTo: .title3))
                    .tracking(6)
                    .focused($focus, equals: .code)
                    .fieldStyle(focus == .code)
                    .onChange(of: code) { if code.count > 6 { code = String(code.prefix(6)) } }
            }
            mainButton("Send my message") { Task { await sendMessage() } }
            Button {
                stage = .form
                out = ""
            } label: {
                Text("Edit the message")
                    .font(.jakarta(14, .bold, relativeTo: .body))
                    .foregroundStyle(Color.soiAccent)
                    .underline(color: .soiGold)
                    .frame(minHeight: 44)
            }
            .frame(maxWidth: .infinity)
            status
        }
    }

    private var thanks: some View {
        Text("\(Text("Thank you.").fontWeight(.bold)) Your message has reached Spirit of Islam. We will reply to you by email, in sha Allah.")
            .font(.jakarta(15.5, relativeTo: .body)).foregroundStyle(Color.soiText).lineSpacing(5)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var whyBox: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(Text("Why a code?").font(.jakarta(13, .bold)).foregroundStyle(Color.soiInk)) Many promotional and automated messages were sent through our old form. A short code sent to your email shows us that a real person wrote the message, and that the reply address is really yours.")
                .padding(.bottom, 6)
            ForEach([
                "Your name and email are used only to reply to you. They are never shown publicly or shared.",
                "Promotional messages (SEO, marketing, crypto and the like) are blocked automatically.",
                "Messages with more than two links are not accepted.",
                "Please write in plain text; up to 3,000 characters.",
            ], id: \.self) { l in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("•")
                    Text(l).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.leading, 6)
            }
        }
        .font(.jakarta(13, relativeTo: .footnote))
        .foregroundStyle(Color.soiMuted)
        .lineSpacing(3)
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.soiCard, in: .rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.soiLine))
    }

    // MARK: pieces

    private func labelled<V: View>(_ t: String, @ViewBuilder _ field: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(t).font(.jakarta(13, .semibold, relativeTo: .subheadline)).foregroundStyle(Color.soiInk)
                .accessibilityHidden(true)
            field().accessibilityLabel(t)
        }
    }

    private func mainButton(_ t: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if busy { ProgressView().tint(.white) }
                Text(t).font(.jakarta(15, .bold, relativeTo: .body))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Color.soiTeal.opacity(busy ? 0.6 : 1), in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.press(0.98))
        .disabled(busy)
    }

    @ViewBuilder
    private var status: some View {
        if !out.isEmpty {
            Text(out)
                .font(.jakarta(13.5, .semibold, relativeTo: .footnote))
                .foregroundStyle(err ? Color.soiCrimson : Color.soiGreen)
                .fixedSize(horizontal: false, vertical: true)
                .onAppear { UIAccessibility.post(notification: .announcement, argument: out) }
                .onChange(of: out) { UIAccessibility.post(notification: .announcement, argument: out) }
        }
    }

    private func say(_ t: String, err e: Bool = false) {
        out = t
        err = e
    }

    // MARK: sending

    private func sendCode() async {
        focus = nil
        let mail = email.trimmingCharacters(in: .whitespaces)
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty, mail.wholeMatch(of: /[^\s@]+@[^\s@]+\.[^\s@]{2,}/) != nil else {
            return say("Please give your name and a valid email.", err: true)
        }
        guard subject != nil else { return say("Please choose what your message is about.", err: true) }
        guard message.trimmingCharacters(in: .whitespacesAndNewlines).count >= 10 else {
            return say("Please write a little more in your message.", err: true)
        }
        let j = await post("code")
        guard j["ok"] as? Bool == true else { return say(j["error"] as? String ?? "Please try again.", err: true) }
        token = j["token"] as? String ?? ""
        stage = .code
        say("")
    }

    private func sendMessage() async {
        focus = nil
        guard code.trimmingCharacters(in: .whitespaces).wholeMatch(of: /\d{6}/) != nil else {
            return say("Please type the 6-digit code from the email.", err: true)
        }
        let j = await post("send")
        guard j["ok"] as? Bool == true else { return say(j["error"] as? String ?? "Please try again.", err: true) }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        stage = .done
    }

    private func post(_ step: String) async -> [String: Any] {
        busy = true
        say(step == "code" ? "Sending the code…" : "Sending your message…")
        defer {
            busy = false
            check = ""
            resetCheck += 1 // a security-check answer works once
        }
        let fields: [(String, String)] = [
            ("name", name.trimmingCharacters(in: .whitespaces)),
            ("email", email.trimmingCharacters(in: .whitespaces)),
            ("subject", subject ?? ""),
            ("message", message),
            ("website", ""),
            ("t", String(Int(opened.timeIntervalSince1970 * 1000))),
            ("step", step),
            ("token", token),
            ("code", code.trimmingCharacters(in: .whitespaces)),
            ("cf-turnstile-response", check),
        ]
        guard let url = URL(string: "\(SOIConfig.site)/api/contact") else { return [:] }
        let boundary = "soi-\(UUID().uuidString)"
        var body = Data()
        for (k, v) in fields {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n".utf8))
        }
        body.append(Data("--\(boundary)--\r\n".utf8))
        var req = URLRequest(url: url, timeoutInterval: 30)
        req.httpMethod = "POST"
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        do {
            let (data, _) = try await URLSession.shared.upload(for: req, from: body)
            return (try JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? ["ok": false]
        } catch {
            return ["ok": false, "error": "No connection. Please try again."]
        }
    }
}

private extension View {
    func fieldStyle(_ on: Bool) -> some View {
        self
            .font(.jakarta(15, .medium, relativeTo: .body))
            .foregroundStyle(Color.soiInk)
            .tint(Color.soiAccent)
            .padding(.horizontal, 14).padding(.vertical, 13)
            .frame(minHeight: 46)
            .background(Color.soiBackground.opacity(0.5), in: .rect(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(on ? Color.soiAccent : Color.soiLine, lineWidth: on ? 2 : 1))
    }
}

/// Cloudflare Turnstile, the same security check as the website (its public site key), in a small web view.
/// UI tests show the plain box instead, since they have no network.
private struct TurnstileCheck: View {
    var reset: Int
    var onToken: (String) -> Void
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if UITest.on {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark").font(.system(size: 17, weight: .bold)).foregroundStyle(Color.soiGreen)
                    Text("Security check").font(.jakarta(14, .semibold)).foregroundStyle(Color.soiInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Cloudflare").font(.jakarta(11, .bold)).foregroundStyle(Color.soiMuted)
                }
                .padding(.horizontal, 14)
                .frame(height: 68)
                .background(Color.soiCard, in: .rect(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.soiLine))
            } else {
                TurnstileWeb(reset: reset) { t in
                    if t == "!error" {
                        failed = true
                        onToken("")
                    } else {
                        failed = false
                        onToken(t)
                    }
                }
                .frame(height: 68)
            }
            if failed {
                Text("The security check could not load. Please check the connection.")
                    .font(.jakarta(12.5, relativeTo: .caption)).foregroundStyle(Color.soiCrimson)
            }
        }
    }
}

private struct TurnstileWeb: UIViewRepresentable {
    var reset: Int
    var onToken: (String) -> Void

    private static let siteKey = "0x4AAAAAAGIBInyu6HviBmV-"
    private static let html = """
    <!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
    <style>html,body{margin:0;padding:0;background:transparent;overflow:hidden}</style>
    <script src="https://challenges.cloudflare.com/turnstile/v0/api.js?onload=soiGo&render=explicit" async defer></script></head>
    <body><div id="t"></div><script>
    function soiGo(){turnstile.render('#t',{sitekey:'\(siteKey)',theme:'auto',size:'flexible',
    callback:function(t){window.webkit.messageHandlers.SoiCheck.postMessage(t)},
    'expired-callback':function(){window.webkit.messageHandlers.SoiCheck.postMessage('')},
    'error-callback':function(){window.webkit.messageHandlers.SoiCheck.postMessage('!error')}});}
    </script></body></html>
    """

    func makeCoordinator() -> Coordinator { Coordinator(onToken: onToken) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "SoiCheck")
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.isScrollEnabled = false
        web.loadHTMLString(Self.html, baseURL: URL(string: SOIConfig.site))
        context.coordinator.lastReset = reset
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        context.coordinator.onToken = onToken
        if context.coordinator.lastReset != reset {
            context.coordinator.lastReset = reset
            web.evaluateJavaScript("try{turnstile.reset()}catch(e){}")
        }
    }

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "SoiCheck")
    }

    @MainActor
    final class Coordinator: NSObject, WKScriptMessageHandler {
        var onToken: (String) -> Void
        var lastReset = 0

        init(onToken: @escaping (String) -> Void) { self.onToken = onToken }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            onToken(message.body as? String ?? "")
        }
    }
}
