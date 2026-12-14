import SwiftUI

/// "Your reading": progress in an issue, suggestions and a topic chart. Until the reader has finished
/// 5 articles on 3 topics it shows a sample, with a note that says so.
struct YourReading: View {
    @Environment(ContentStore.self) private var content
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @State private var panel = 0

    var body: some View {
        if let data = ReadingData.make(content: content, read: store.read) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Your reading")
                    .font(.cita(22, relativeTo: .title2))
                    .foregroundStyle(Color.soiInk)
                    .accessibilityAddTraits(.isHeader)
                if data.demo { demoNote.padding(.top, 14) }
                Picker("Show", selection: $panel.animation(.soiSnappy)) {
                    Text("Progress").tag(0)
                    Text("For you").tag(1)
                    Text("Topics").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.top, 14)
                Group {
                    switch panel {
                    case 0: ProgressPanel(data: data)
                    case 1: Suggestions(data: data)
                    default: TopicsPanel(data: data)
                    }
                }
                .padding(.top, 18)
                .transition(.opacity)
                .id(panel)
            }
            .padding(18)
            .background(Color.soiCard, in: .rect(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.soiLine))
            .padding(.horizontal, 14)
            .padding(.top, 28)
        }
    }

    private var demoNote: some View {
        let signedIn = store.signedIn
        return VStack(alignment: .leading, spacing: 4) {
            Text(signedIn ? "A sample for now" : "This is how it will look")
                .font(.cita(17.6, relativeTo: .headline))
                .foregroundStyle(Color(light: 0x173A48, dark: 0xEEEEE5))
            Text(signedIn
                 ? "Read a few more articles on different topics and your own progress, suggestions and topics will replace this sample."
                 : "Sign in and start reading: your own progress, suggestions and topics appear here, on every device.")
                .font(.jakarta(13.5, relativeTo: .subheadline))
                .lineSpacing(4)
                .foregroundStyle(Color(light: 0x4A5A60, dark: 0xC9D2D4))
                .fixedSize(horizontal: false, vertical: true)
            if !signedIn {
                Button { router.go(.signIn) } label: {
                    Text("Sign in")
                        .font(.jakarta(14, .bold, relativeTo: .subheadline))
                        .foregroundStyle(Color.soiOnAccent)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color.soiAccent, in: .rect(cornerRadius: 12))
                }
                .buttonStyle(.press)
                .padding(.top, 8)
            }
        }
        .padding(14)
        .background(Color(light: 0xFBF7DF, dark: 0x2A2A1C), in: .rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color(light: 0xEFE6B0, dark: 0x4A4626)))
    }
}

/// A small random generator that gives the same numbers all day, so suggestions stay put.
struct DayRandom: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// The figures behind the three panels.
struct ReadingData {
    let demo: Bool
    let recentSlug: String
    let recentPeriod: String
    let done: Int
    let total: Int
    let next: ArticleIndex?
    let suggestions: [(ArticleIndex, String)]
    let parts: [(String, Int)]
    let readCount: Int

    @MainActor static func make(content: ContentStore, read realRead: [String: [String: Int]]) -> ReadingData? {
        let all = content.articles
        guard !all.isEmpty, !content.issueIndex.isEmpty, let latest = content.issueIndex.keys.sorted().last else { return nil }
        var by: [String: [ArticleIndex]] = [:]
        for a in all { by[a.slug, default: []].append(a) }

        var read = realRead
        var realN = 0
        var realT = Set<String>()
        for a in all where realRead[a.slug]?[a.articleID] != nil {
            realN += 1
            realT.formUnion(a.topics)
        }
        let demo = realN < 5 || realT.count < 3
        let nowMs = Int(Clock.now.timeIntervalSince1970 * 1000)
        if demo {
            var fake: [String: [String: Int]] = [:]
            func mark(_ a: ArticleIndex, _ k: Int) { fake[a.slug, default: [:]][a.articleID] = nowMs - k * 3_600_000 }
            for (k, a) in (by[latest] ?? []).prefix(7).enumerated() { mark(a, k) }
            let others = all.filter { !$0.topics.isEmpty && $0.slug != latest }
            let every = others.enumerated().filter { $0.offset % 37 == 0 }.map(\.element).prefix(12)
            for (k, a) in every.enumerated() { mark(a, k + 8) }
            read = fake
        }
        func isRead(_ a: ArticleIndex) -> Bool { read[a.slug]?[a.articleID] != nil }

        // 1. progress: the issue read most recently, else the latest
        var recent = latest
        var best = -1
        for (s, m) in read.sorted(by: { $0.key < $1.key }) {
            let t = m.values.max() ?? 0
            if t > best { best = t; recent = s }
        }
        if content.issueIndex[recent] == nil { recent = latest }
        let list = by[recent] ?? []
        let done = list.filter(isRead).count
        let cnt = content.issueIndex[recent]?.count ?? 0
        let total = cnt > 0 ? cnt : list.count
        let next = list.first { !isRead($0) }

        // 3. topics of the articles read
        var tc: [String: Int] = [:]
        var nread = 0
        for a in all where isRead(a) {
            nread += 1
            for t in a.topics.isEmpty ? ["Other"] : a.topics { tc[t, default: 0] += 1 }
        }
        let tops = tc.keys.sorted { (tc[$0]!, $1) > (tc[$1]!, $0) }
        var parts = tops.prefix(4).map { ($0, tc[$0]!) }
        let rest = tops.dropFirst(4).reduce(0) { $0 + tc[$1]! }
        if rest > 0 { parts.append(("Other topics", rest)) }

        // 2. suggestions: unread articles on your top topics, then the latest issue, then the archive
        var rnd = DayRandom(state: UInt64(nowMs / 86_400_000))
        var pick: [(ArticleIndex, String)] = []
        var seen = Set<String>()
        func add(_ a: ArticleIndex?, _ why: String) {
            guard let a, !isRead(a), pick.count < 3, seen.insert(a.id).inserted else { return }
            pick.append((a, why))
        }
        for t in tops.prefix(2) {
            let l = all.filter { $0.topics.contains(t) && !isRead($0) }
            for _ in 0..<3 where !l.isEmpty { add(l[Int.random(in: 0..<l.count, using: &rnd)], "Because you read about \(t)") }
        }
        for a in by[latest] ?? [] { add(a, "From the latest issue") }
        var k = 0
        while k < 20 && pick.count < 3 { add(all[Int.random(in: 0..<all.count, using: &rnd)], "From the archive"); k += 1 }

        return ReadingData(demo: demo, recentSlug: recent, recentPeriod: content.issueIndex[recent]?.period ?? "",
                           done: done, total: total, next: next, suggestions: pick, parts: parts, readCount: nread)
    }
}

private func abbr(_ period: String) -> String {
    period.replacingOccurrences(of: #"([A-Za-z]{3})[a-z]+"#, with: "$1", options: .regularExpression)
}

private struct ProgressPanel: View {
    let data: ReadingData
    @Environment(Router.self) private var router
    @State private var shown = 0.0

    var body: some View {
        let pc = data.total > 0 ? Int((Double(data.done) / Double(data.total) * 100).rounded()) : 0
        let n = data.next
        HStack(spacing: 16) {
            ZStack {
                Circle().stroke(Color(light: 0xEEEEE5, dark: 0x1D3A46), lineWidth: 10.4)
                Circle().trim(from: 0, to: shown)
                    .stroke(Color.soiAccent, style: StrokeStyle(lineWidth: 10.4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(pc)%").font(.cita(22, bold: true, relativeTo: .title3)).foregroundStyle(Color.soiInk)
                    Text(abbr(data.recentPeriod)).font(.jakarta(9.5, relativeTo: .caption2)).foregroundStyle(Color.soiMuted)
                        .lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: 62)
                }
            }
            .padding(8.7)
            .frame(width: 104, height: 104)
            .accessibilityElement()
            .accessibilityLabel("\(pc) percent of \(data.recentPeriod) read")
            .onAppear { withAnimation(.easeOut(duration: 0.9)) { shown = Double(pc) / 100 } }

            VStack(alignment: .leading, spacing: 0) {
                Text("\(data.done) of \(data.total) articles").font(.cita(18.4, bold: true, relativeTo: .headline)).foregroundStyle(Color.soiInk)
                Text(n.map { "Next: \($0.title) · \($0.minutes) min" } ?? "Issue complete, well done!")
                    .font(.jakarta(13, relativeTo: .subheadline))
                    .foregroundStyle(Color.soiMuted)
                    .lineLimit(2)
                    .padding(.top, 4)
                Button {
                    if let n { router.go(.issue(slug: n.slug, article: n.articleID)) } else { router.show(.archive) }
                } label: {
                    Text(n == nil ? "Choose another issue" : data.done > 0 ? "Continue" : "Start reading")
                        .font(.jakarta(13.5, .bold, relativeTo: .subheadline))
                        .foregroundStyle(n != nil ? Color.soiOnAccent : Color.soiAccent)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 40)
                        .background(n != nil ? Color.soiAccent : .clear, in: .capsule)
                        .overlay(Capsule().strokeBorder(n != nil ? .clear : Color.soiAccent, lineWidth: 1.5))
                }
                .buttonStyle(.press)
                .padding(.top, 10)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct Suggestions: View {
    let data: ReadingData
    @Environment(ContentStore.self) private var content
    @Environment(Router.self) private var router

    var body: some View {
        VStack(spacing: 0) {
            ForEach(data.suggestions, id: \.0.id) { item in
                let (a, why) = item
                Button { router.go(.issue(slug: a.slug, article: a.articleID)) } label: {
                    HStack(spacing: 12) {
                        Cover(slug: a.slug, period: content.issueIndex[a.slug]?.period ?? "", width: 44, radius: 4, shadow: false)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(a.title).font(.cita(16.3, relativeTo: .headline)).foregroundStyle(Color.soiInk).lineLimit(2)
                            Text("\(why) · \(content.issueIndex[a.slug]?.period ?? "")")
                                .font(.jakarta(12, relativeTo: .caption)).foregroundStyle(Color.soiMuted).lineLimit(2)
                        }
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.press)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private let donut: [Color] = [Color(hex: 0x204E60), Color(hex: 0xD4CC73), Color(hex: 0xEA3451), Color(hex: 0x7FA7B5), Color(hex: 0xB49A6A)]

private struct TopicsPanel: View {
    let data: ReadingData

    var body: some View {
        if data.readCount == 0 {
            Text("Read a few articles and a picture of your reading appears here, by topic.")
                .font(.jakarta(13.5, relativeTo: .subheadline)).foregroundStyle(Color.soiMuted)
        } else {
            let tot = max(1, data.parts.reduce(0) { $0 + $1.1 })
            HStack(spacing: 18) {
                ZStack {
                    ForEach(data.parts.indices, id: \.self) { k in
                        let start = Double(data.parts.prefix(k).reduce(0) { $0 + $1.1 }) / Double(tot)
                        let end = start + Double(data.parts[k].1) / Double(tot)
                        Circle().trim(from: start, to: end)
                            .stroke(donut[k % donut.count], lineWidth: 14)
                            .rotationEffect(.degrees(-90))
                    }
                    VStack(spacing: 0) {
                        Text("\(data.readCount)").font(.cita(22, bold: true, relativeTo: .title3)).foregroundStyle(Color.soiInk)
                        Text("read").font(.jakarta(10, relativeTo: .caption2)).foregroundStyle(Color.soiMuted)
                    }
                }
                .padding(11)
                .frame(width: 92, height: 92)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(data.parts.indices, id: \.self) { k in
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 3).fill(donut[k % donut.count]).frame(width: 10, height: 10)
                            Text(data.parts[k].0).font(.jakarta(13, relativeTo: .subheadline)).foregroundStyle(Color.soiInk).lineLimit(1)
                            Spacer(minLength: 4)
                            Text("\(Int((Double(data.parts[k].1) / Double(tot) * 100).rounded()))%")
                                .font(.jakarta(13, relativeTo: .subheadline)).foregroundStyle(Color.soiMuted)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}
