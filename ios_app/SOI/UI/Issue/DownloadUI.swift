import SwiftUI

/// The pieces that keep recordings for listening without internet: the round arrow in an article's listen
/// card, the "Download all" card on an issue's Audio only tab, and the small mark on a saved row.

/// Round button beside Read along · Speed · Sleep: an arrow, a ring while it downloads, a tick once saved.
struct DownloadChip: View {
    let issue: IssueData
    let article: Article
    @Environment(Downloads.self) private var downloads
    @Environment(Router.self) private var router
    @State private var ask = false

    var body: some View {
        let saved = downloads.isSaved(article.audio)
        let p = downloads.progress(article.audio)
        Button(action: tap) {
            ZStack {
                Circle().fill(saved ? Color.soiGold : Color.white.opacity(0.12))
                if let p {
                    ProgressRing(value: p, color: .soiGold, track: .white.opacity(0.2))
                        .frame(width: 18, height: 18)
                } else {
                    Image(systemName: saved ? "checkmark" : "arrow.down")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(saved ? Color.soiTealDeep : .white)
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .frame(width: 36, height: 36)
        }
        .buttonStyle(.press)
        .accessibilityLabel(label(p, saved: saved))
        .accessibilityHint(p != nil ? "Stops the download" : saved ? "Removes the recording from this phone" : "")
        .sensoryFeedback(.success, trigger: saved) { !$0 && $1 }
        .confirmationDialog("Remove this recording?", isPresented: $ask, titleVisibility: .visible) {
            Button("Remove from this phone", role: .destructive) {
                downloads.remove(article.audio)
                router.say("Removed from this phone")
            }
            Button("Keep it", role: .cancel) {}
        } message: {
            Text("“\(article.title)” is saved on this phone. Removing it frees space; you can still listen with internet.")
        }
    }

    private func label(_ p: Double?, saved: Bool) -> String {
        guard let p else { return saved ? "Saved on this phone" : "Download to listen offline" }
        return p < 0 ? "Downloading, starting" : "Downloading, \(Int(p * 100)) percent"
    }

    private func tap() {
        if downloads.progress(article.audio) != nil {
            downloads.cancel(article.audio)
            router.say("Download stopped")
        } else if downloads.isSaved(article.audio) {
            ask = true
        } else {
            router.say("Downloading for offline…")
            Task {
                let ok = await downloads.fetch(issue, article)
                if ok { router.say("Saved on this phone") } else if !downloads.isSaved(article.audio) && downloads.progress(article.audio) == nil {
                    router.say("No internet – try again later")
                }
            }
        }
    }
}

/// Top of the Audio only tab: keep every recording of the issue in one go.
struct DownloadAllCard: View {
    let issue: IssueData
    @Environment(Downloads.self) private var downloads
    @Environment(Router.self) private var router
    @State private var running = false
    @State private var stop = false

    var body: some View {
        let l = issue.withAudio
        let have = l.filter { downloads.isSaved($0.audio) }
        let all = have.count == l.count
        let bytes = have.reduce(0) { $0 + (downloads.saved($1.audio)?.bytes ?? 0) }
        let head: String = all ? "All \(l.count) recordings are on this phone"
            : running ? "Downloading \(min(have.count + 1, l.count)) of \(l.count)…"
            : have.isEmpty ? "Listen without internet" : "\(have.count) of \(l.count) recordings on this phone"
        let sub: String = all ? "They play without internet · \(sizeLabel(bytes))"
            : running ? "You can keep reading and listening meanwhile"
            : have.isEmpty ? "Save all \(l.count) recordings of this issue on your phone" : "Download the rest to listen anywhere"

        if !l.isEmpty {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    icon(all: all)
                    words(head, sub)
                    if !all { button(have: have.count) }
                }
                HStack(alignment: .top, spacing: 12) {
                    icon(all: all)
                    VStack(alignment: .leading, spacing: 10) {
                        words(head, sub)
                        if !all { button(have: have.count) }
                    }
                }
            }
            .padding(.vertical, 12).padding(.leading, 14).padding(.trailing, 12)
            .background(Color.soiTeal, in: .rect(cornerRadius: 20))
            .environment(\.colorScheme, .dark)
            .accessibilityElement(children: .contain)
        }
    }

    private func icon(all: Bool) -> some View {
        ZStack {
            Circle().fill(.white.opacity(0.12))
            if running {
                ProgressView().tint(Color.soiGold)
            } else {
                Image(systemName: all ? "checkmark" : "arrow.down")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.soiGold)
            }
        }
        .frame(width: 42, height: 42)
        .accessibilityHidden(true)
    }

    private func words(_ head: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(head).font(.jakarta(14.5, .bold, relativeTo: .subheadline)).foregroundStyle(.white)
            Text(sub).font(.jakarta(12.5, relativeTo: .caption)).foregroundStyle(.white.opacity(0.78))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func button(have: Int) -> some View {
        Button { running ? cancel() : start() } label: {
            Text(running ? "Stop" : have > 0 ? "Get the rest" : "Download all")
                .font(.jakarta(13, .bold, relativeTo: .footnote))
                .foregroundStyle(running ? Color.white : Color.soiTealDeep)
                .padding(.horizontal, 14).frame(minHeight: 36)
                .background(running ? Color.white.opacity(0.14) : Color.soiGold, in: .capsule)
        }
        .buttonStyle(.press)
        .accessibilityLabel(running ? "Stop downloading" : "Download all recordings")
    }

    private func start() {
        let todo = issue.withAudio.filter { !downloads.isSaved($0.audio) }
        running = true
        stop = false
        Task {
            var failed = 0
            for a in todo {
                if stop { break }
                let ok = await downloads.fetch(issue, a)
                if !ok && !stop { failed += 1 }
            }
            running = false
            guard !stop else { return }
            router.say(failed > 0 ? "\(failed) could not be saved – check your connection" : "All recordings of this issue are on this phone")
        }
    }

    private func cancel() {
        stop = true
        for a in issue.withAudio { if downloads.progress(a.audio) != nil { downloads.cancel(a.audio) } }
        running = false
        router.say("Download stopped")
    }
}

/// the little "Offline" mark beside a recording that is on the phone, or "Saving 40%" while it comes in
struct SavedMark: View {
    let url: URL?
    @Environment(Downloads.self) private var downloads

    var body: some View {
        if let p = downloads.progress(url) {
            HStack(spacing: 4) {
                ProgressRing(value: p, color: .soiAccent, track: .soiTrack).frame(width: 11, height: 11)
                Text(p < 0 ? "Saving" : "Saving \(Int(p * 100))%")
            }
            .font(.jakarta(11.5, .bold, relativeTo: .caption2))
            .foregroundStyle(Color.soiAccent)
        } else if downloads.isSaved(url) {
            Label("Offline", systemImage: "arrow.down.circle.fill")
                .font(.jakarta(11.5, .bold, relativeTo: .caption2))
                .foregroundStyle(Color.soiAccent)
                .accessibilityLabel("Saved for offline")
        }
    }
}

/// A thin ring that fills as a download comes in; spins while the size is unknown.
struct ProgressRing: View {
    let value: Double
    let color: Color
    let track: Color
    @State private var spin = false

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: 2.4)
            Circle()
                .trim(from: 0, to: value < 0 ? 0.3 : max(0.04, value))
                .stroke(color, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                .rotationEffect(.degrees(-90 + (value < 0 && spin ? 360 : 0)))
                .animation(value < 0 ? .linear(duration: 0.9).repeatForever(autoreverses: false) : .smooth, value: spin)
                .animation(.smooth, value: value)
        }
        .onAppear { spin = true }
        .accessibilityHidden(true)
    }
}
