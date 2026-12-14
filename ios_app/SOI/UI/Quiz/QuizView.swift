import SwiftUI

/// The quiz of an issue: the dove greets you, then one question per screen with a timer, a streak and
/// gems, an answer bubble with the reason, and a result ring with confetti.
struct QuizView: View {
    let slug: String

    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Step { case intro, ask, result }

    @State private var issue: IssueData?
    @State private var step = Step.intro
    @State private var at = 0
    @State private var score = 0
    @State private var streak = 0
    @State private var best = 0
    @State private var gems = 0
    @State private var picked: Int?
    /// the option checked, -1 when time ran out
    @State private var chosen: Int?
    @State private var answers: [Bool] = []
    @State private var started = Date.now
    @State private var shake = 0

    private var qs: [QuizQuestion] { issue?.quiz ?? [] }
    private var seconds: Int { issue?.quizSeconds ?? 30 }
    private var locked: Bool { chosen != nil }
    /// screenshots stop the clock so the picture stays still
    private var clockRuns: Bool { !UITest.on }

    var body: some View {
        VStack(spacing: 0) {
            if issue == nil {
                ProgressView().tint(Color.soiAccent).frame(maxHeight: .infinity)
            } else {
                top
                if step == .ask { stats }
                ScrollViewReader { proxy in
                    ScrollView {
                        Group {
                            switch step {
                            case .intro: intro
                            case .ask: question
                            case .result: result
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .frame(maxWidth: 640)
                        .frame(maxWidth: .infinity)
                        Color.clear.frame(height: 1).id("end")
                    }
                    .onChange(of: chosen) { _, c in
                        guard c != nil else { return }
                        withAnimation(.soiSmooth.delay(0.08)) { proxy.scrollTo("end", anchor: .bottom) }
                    }
                }
                .overlay { if step == .result && !reduceMotion && clockRuns { Confetti().allowsHitTesting(false) } }
                foot
            }
        }
        .background(Color.soiBackground)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task {
            issue = await IssueLoader.shared.load(slug)
            if UITest.on, UserDefaults.standard.string(forKey: "SOI_QUIZ") == "answered", !qs.isEmpty {
                ask()
                picked = qs[0].answer
                answer(qs[0].answer)
            } else if UITest.on, UserDefaults.standard.string(forKey: "SOI_QUIZ") == "result" {
                answers = qs.indices.map { $0 != 2 }
                score = answers.filter { $0 }.count
                gems = score * 10 + 10
                best = 4
                step = .result
            }
        }
        .sensoryFeedback(trigger: chosen) { _, c in
            guard let c, let q = qs[safe: at] else { return nil }
            return c == q.answer ? .success : .error
        }
    }

    // MARK: parts

    private var top: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.soiMuted)
                    .frame(width: 40, height: 40)
                    .background(Color.soiCard, in: .circle)
                    .overlay(Circle().strokeBorder(Color.soiLine))
            }
            .buttonStyle(.press)
            .accessibilityLabel("Close quiz")
            if step == .ask {
                HStack(spacing: 4) {
                    ForEach(qs.indices, id: \.self) { k in
                        Capsule()
                            .fill(k < answers.count ? (answers[k] ? Color.soiGreen : Color.soiCrimson) : k == at ? Color.soiGold : Color.soiLine)
                            .frame(height: 7)
                    }
                }
                .animation(.soiSnappy, value: answers.count)
                .accessibilityElement()
                .accessibilityLabel("Question \(at + 1) of \(qs.count)")
            } else {
                Text(step == .intro ? "Quiz · \(issue?.period ?? "Spirit of Islam")" : "Your result")
                    .font(.cita(18, relativeTo: .headline))
                    .foregroundStyle(Color.soiInk)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private var stats: some View {
        HStack(spacing: 8) {
            chip("flame.fill", Color(hex: 0xE8772E), "\(streak)").accessibilityLabel("Streak \(streak)")
            chip("diamond.fill", Color(hex: 0x3B82C4), "\(gems)").accessibilityLabel("\(gems) gems")
            Spacer()
            if clockRuns && !locked {
                TimelineView(.periodic(from: started, by: 0.2)) { ctx in
                    let left = max(0, Double(seconds) - ctx.date.timeIntervalSince(started))
                    timer(left)
                        .onChange(of: left <= 0) { _, out in if out { answer(-1) } }
                }
            } else {
                timer(clockRuns ? 0 : Double(seconds) * 0.7)
            }
            Text("\(at + 1) / \(qs.count)")
                .font(.jakarta(12.5, .bold, relativeTo: .caption).monospacedDigit())
                .foregroundStyle(Color.soiMuted)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private func timer(_ left: Double) -> some View {
        let low = left <= 10
        return ZStack {
            Circle().stroke(Color.soiLine, lineWidth: 3.2)
            Circle().trim(from: 0, to: max(0, left / Double(seconds)))
                .stroke(low ? Color.soiCrimson : Color.soiAccent, style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(left.rounded(.up)))")
                .font(.jakarta(12, .heavy, relativeTo: .caption).monospacedDigit())
                .foregroundStyle(low ? Color.soiCrimson : Color.soiInk)
        }
        .frame(width: 36, height: 36)
        .accessibilityElement()
        .accessibilityLabel("\(Int(left.rounded(.up))) seconds left")
    }

    private func chip(_ icon: String, _ tint: Color, _ text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 13, weight: .bold)).foregroundStyle(tint)
            Text(text).font(.jakarta(12.5, .heavy, relativeTo: .caption).monospacedDigit()).foregroundStyle(Color.soiInk)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 11).frame(height: 30)
        .background(Color.soiCard, in: .capsule)
        .overlay(Capsule().strokeBorder(Color.soiLine))
        .accessibilityElement()
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 12) {
            Bubble {
                Text("Assalamu alaikum! Here are \(Text("\(qs.count) short questions").bold()) from \(issue?.number.map { "Issue \($0)" } ?? "this issue").")
            }
            Bubble(delay: 0.25) {
                Text("You have \(seconds) seconds for each. A right answer earns \(Text("10 gems").bold()), and three in a row add a bonus.")
            }
            if let b = store.quizBest(slug) {
                Bubble(delay: 0.5) {
                    Text("Your best so far: \(Text("\(b) of \(qs.count)").bold()). Shall we try again?")
                }
            }
        }
    }

    @ViewBuilder
    private var question: some View {
        if let q = qs[safe: at] {
            let ok = chosen != nil && chosen == q.answer
            let why = (chosen ?? -1) >= 0 ? q.options[chosen!].why : ""
            let reply = ok ? (q.rationale.isEmpty ? why : q.rationale) : [why, q.rationale].filter { !$0.isEmpty }.joined(separator: " ")
            let won = 10 + (streak % 3 == 0 && ok ? 10 : 0)
            VStack(alignment: .leading, spacing: 12) {
                Bubble {
                    VStack(alignment: .leading, spacing: 4) {
                        if !q.article.isEmpty {
                            Text("FROM “\(q.article.uppercased())”")
                                .font(.jakarta(10.5, .heavy, relativeTo: .caption2)).tracking(0.8)
                                .foregroundStyle(Color.soiKicker)
                        }
                        Text(q.q).font(.cita(19, relativeTo: .title3)).foregroundStyle(Color.soiInk)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                .id("q\(at)")
                VStack(spacing: 9) {
                    ForEach(q.options.indices, id: \.self) { k in option(q, k) }
                }
                .padding(.leading, 43)
                if locked {
                    Bubble(tint: ok ? .okBg : .noBg) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 4) {
                                Text(ok ? "\(["Masha’Allah, right!", "Well done!", "Correct!"][at % 3]) +\(won)" : chosen! < 0 ? "Time is up." : "Not quite.")
                                    .font(.jakarta(14.5, .heavy, relativeTo: .body))
                                if ok { Image(systemName: "diamond.fill").font(.system(size: 13)).foregroundStyle(Color(hex: 0x3B82C4)).accessibilityLabel("gems") }
                            }
                            if !reply.isEmpty { Text(reply).font(.jakarta(13.5, relativeTo: .subheadline)) }
                            if !q.link.isEmpty {
                                Button {
                                    dismiss()
                                    router.go(.issue(slug: slug, article: q.link))
                                } label: {
                                    Label("Read it in the article\(q.page.map { " · page \($0)" } ?? "")", systemImage: "book")
                                        .font(.jakarta(12.5, .bold, relativeTo: .caption))
                                        .underline()
                                        .foregroundStyle(Color.soiAccent)
                                }
                                .padding(.top, 4)
                            }
                        }
                        .foregroundStyle(Color.soiInk)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    private func option(_ q: QuizQuestion, _ k: Int) -> some View {
        let sel = !locked && picked == k
        let isOk = locked && k == q.answer
        let isNo = locked && k == chosen && k != q.answer
        let dim = locked && !isOk && !isNo
        let border: Color = isOk ? .soiGreen : isNo ? .soiCrimson : sel ? .soiAccent : .soiLine
        let bg: Color = isOk ? .okBg : isNo ? .noBg : sel ? Color(light: 0xEEF3F4, dark: 0x1B3A47) : .soiCard
        let ink: Color = isOk ? .okInk : isNo ? .noInk : .soiInk
        let letterBg: Color = isOk ? .soiGreen : isNo ? .soiCrimson : sel ? .soiAccent : .soiTrack
        let letter = String(Array("ABCD")[min(k, 3)])
        return Button { if !locked { withAnimation(.soiSnappy) { picked = k } } } label: {
            HStack(spacing: 11) {
                Text(letter)
                    .font(.jakarta(12.5, .heavy, relativeTo: .caption))
                    .foregroundStyle(letterBg == .soiTrack ? Color.soiInk : (sel ? Color.soiOnAccent : .white))
                    .frame(width: 28, height: 28)
                    .background(letterBg, in: .rect(cornerRadius: 9))
                Text(q.options[k].text)
                    .font(.jakarta(14, .semibold, relativeTo: .body))
                    .foregroundStyle(ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if isOk { Image(systemName: "checkmark").font(.system(size: 16, weight: .heavy)).foregroundStyle(Color.soiGreen) }
            }
            .padding(12)
            .background(bg, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(border, lineWidth: 2))
            .background(alignment: .bottom) {
                // the thicker lower edge, like a key you can press
                RoundedRectangle(cornerRadius: 16).fill(border).offset(y: 2)
            }
            .opacity(dim ? 0.55 : 1)
            .modifier(Shake(amount: isNo && !reduceMotion ? CGFloat(shake) : 0))
        }
        .buttonStyle(.press(0.98))
        .disabled(locked)
        .accessibilityLabel("Option \(letter): \(q.options[k].text)")
        .accessibilityValue(isOk ? "Right answer" : isNo ? "Your answer, not right" : sel ? "Selected" : "")
    }

    private var result: some View {
        let n = qs.count
        let pct = n == 0 ? 0 : Double(score) / Double(n)
        let msg = pct >= 0.9 ? "Masha’Allah! Excellent." : pct >= 0.6 ? "Very good, well done." : pct >= 0.3 ? "A good start. Read again and try once more." : "Every reading teaches something. Try again."
        return VStack(spacing: 14) {
            ResultRing(value: pct, animate: clockRuns && !reduceMotion) {
                Text("\(Text("\(score)").font(.cita(46, relativeTo: .largeTitle)).foregroundStyle(Color.soiInk))\(Text("/\(n)").font(.cita(20)).foregroundStyle(Color.soiMuted))")
            }
            .frame(width: 170, height: 170)
            .padding(.top, 10)
            .accessibilityElement()
            .accessibilityLabel("\(score) of \(n)")
            Bubble {
                Text("\(Text(msg).bold())\nYou earned \(Text("\(gems) gems").bold())\(best >= 3 ? " and your best run was " : "")\(Text(best >= 3 ? "\(best) in a row" : "").bold()).")
            }
            FlowRow(spacing: 6) {
                ForEach(answers.indices, id: \.self) { k in
                    Text("\(k + 1)")
                        .font(.jakarta(12, .heavy, relativeTo: .caption))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(answers[k] ? Color.soiGreen : Color.soiCrimson, in: .circle)
                        .accessibilityLabel("Question \(k + 1), \(answers[k] ? "right" : "not right")")
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var foot: some View {
        let q = step == .ask ? qs[safe: at] : nil
        let ok = q != nil && chosen == q?.answer
        let disabled = step == .ask && !locked && picked == nil
        let label = switch step {
        case .intro: "Begin the quiz"
        case .ask: !locked ? "Check" : (at < qs.count - 1 ? "Continue" : "See my result")
        case .result: "Back to the issue"
        }
        let bg: Color = disabled ? Color(light: 0xD9D6C9, dark: 0x22404C) : locked ? (ok ? .soiGreen : .soiCrimson) : .soiTeal
        let edge: Color = disabled ? Color(light: 0xC9C6B6, dark: 0x1A3440) : locked ? (ok ? .okInk : .noInk) : .soiTealDark
        return VStack(spacing: 8) {
            if step == .result {
                HStack(spacing: 8) {
                    ShareLink(item: shareText) {
                        Label("Share my score", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(Outline())
                    Button("Try again") { again() }.buttonStyle(Outline())
                }
            }
            Button(action: go) {
                Text(label)
                    .font(.jakarta(16, .heavy, relativeTo: .headline))
                    .foregroundStyle(disabled ? Color.soiMuted : .white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(bg, in: .rect(cornerRadius: 16))
                    .background(edge, in: RoundedRectangle(cornerRadius: 16).offset(y: 4))
                    .padding(.bottom, 4)
            }
            .buttonStyle(.press(0.98))
            .disabled(disabled)
            .animation(.soiSnappy, value: label)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .frame(maxWidth: 640)
    }

    private var shareText: String {
        "I scored \(score) of \(qs.count) in the Spirit of Islam quiz\(issue?.number.map { " (Issue \($0))" } ?? "")\n\(SOIConfig.site)/issues/\(slug)/#soi-quiz"
    }

    // MARK: steps

    private func ask() {
        withAnimation(.soiSnappy) {
            step = .ask
            picked = nil
            chosen = nil
        }
        started = .now
    }

    private func answer(_ k: Int) {
        guard !locked, let q = qs[safe: at] else { return }
        let ok = k == q.answer
        withAnimation(.soiSnappy) {
            chosen = k
            answers.append(ok)
            if ok {
                score += 1
                streak += 1
                best = max(best, streak)
                gems += 10 + (streak % 3 == 0 ? 10 : 0)
            } else {
                streak = 0
            }
        }
        if !ok && k >= 0 { withAnimation(.linear(duration: 0.35)) { shake += 1 } }
        UIAccessibility.post(notification: .announcement, argument: ok ? "Right" : k < 0 ? "Time is up" : "Not quite")
    }

    private func next() {
        if at < qs.count - 1 {
            at += 1
            ask()
        } else {
            store.finishQuiz(slug, score: score, gems: gems)
            withAnimation(.soiSmooth) { step = .result }
        }
    }

    private func again() {
        at = 0; score = 0; streak = 0; best = 0; gems = 0
        answers = []
        ask()
    }

    private func go() {
        switch step {
        case .intro: at = 0; ask()
        case .ask: if !locked { if let p = picked { answer(p) } } else { next() }
        case .result: dismiss()
        }
    }
}

// MARK: pieces

private extension Color {
    static let okBg = Color(light: 0xE6F3EC, dark: 0x173A2A)
    static let okInk = Color(light: 0x1E6B43, dark: 0x7FD3A3)
    static let noBg = Color(light: 0xFDECEF, dark: 0x3E1A22)
    static let noInk = Color(light: 0xA31F35, dark: 0xF59AAA)
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

/// a chat bubble from the dove
private struct Bubble<Content: View>: View {
    var tint: Color = .soiCard
    var delay: Double = 0
    @ViewBuilder var content: Content
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .bottom, spacing: 9) {
            Image("Pigeon").resizable().interpolation(.high).scaledToFit()
                .frame(width: 22, height: 22)
                .frame(width: 34, height: 34)
                .background(Color.soiTeal, in: .circle)
                .accessibilityHidden(true)
            content
                .font(.jakarta(14.5, relativeTo: .body))
                .foregroundStyle(Color.soiInk)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(tint, in: UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 5, bottomTrailingRadius: 18, topTrailingRadius: 18))
                .shadow(color: .black.opacity(0.05), radius: 1, y: 1)
            Spacer(minLength: 0)
        }
        .opacity(shown || reduceMotion ? 1 : 0)
        .offset(y: shown || reduceMotion ? 0 : 10)
        .onAppear { withAnimation(.soiSmooth.delay(delay)) { shown = true } }
    }
}

private struct ResultRing<Label: View>: View {
    let value: Double
    let animate: Bool
    @ViewBuilder var label: Label
    @State private var shown = 0.0

    var body: some View {
        ZStack {
            Circle().stroke(Color.soiLine, lineWidth: 14)
            Circle().trim(from: 0, to: shown)
                .stroke(Color.soiGold, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
            label
        }
        .padding(18)
        .onAppear {
            if animate { withAnimation(.timingCurve(0.2, 0.7, 0.2, 1, duration: 1.6)) { shown = value } } else { shown = value }
        }
    }
}

private struct Shake: GeometryEffect {
    var amount: CGFloat
    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let t = amount - amount.rounded(.down)
        return ProjectionTransform(CGAffineTransform(translationX: sin(t * .pi * 4) * 6 * (1 - t), y: 0))
    }
}

private struct Outline: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.jakarta(14, .bold, relativeTo: .subheadline))
            .foregroundStyle(Color.soiAccent)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Color.soiCard, in: .rect(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.soiAccent, lineWidth: 1.5))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.soiSnappy, value: configuration.isPressed)
    }
}

/// a short shower of paper pieces over the result
private struct Confetti: View {
    @State private var start = Date.now
    private static let colors: [Color] = [.soiGold, .soiCrimson, Color(hex: 0x7FA7B5), .soiTeal]

    var body: some View {
        TimelineView(.animation) { ctx in
            let t = ctx.date.timeIntervalSince(start) / 2.8
            Canvas { g, size in
                guard t < 2 else { return }
                for k in 0..<18 {
                    let lag = Double(k % 6) * 0.25 / 2.8
                    guard t >= lag else { continue }
                    let local = (t - lag).truncatingRemainder(dividingBy: 1)
                    let x = size.width * Double(k * 37 % 100) / 100
                    let y = -20 + (size.height + 40) * local
                    var c = g
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .radians(local * .pi * 4 * (k.isMultiple(of: 2) ? 1 : -1)))
                    c.fill(Path(roundedRect: CGRect(x: -4, y: -7, width: 8, height: 14), cornerRadius: 2),
                           with: .color(Self.colors[k % 4].opacity(1 - local * 0.6)))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
