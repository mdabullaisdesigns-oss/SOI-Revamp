import SwiftUI
import AVKit
import Combine

let soiVideos = [
    ("soi-intro", "Spirit of Islam, now as an app and website"),
    ("guide-1-read-along", "Listen with read-along"),
    ("guide-2-offline", "Save issues for offline"),
    ("guide-3-quizzes", "Earn gems with quizzes"),
    ("guide-4-share", "Share an article"),
]

/// The "How to use SOI" videos: Apple's own player on dark teal, "k of 4 · title" on top, the magazine
/// audio pauses, and at the end the next guide follows after 3 seconds.
struct VideoView: View {
    let name: String

    @Environment(AudioEngine.self) private var engine
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var k = 0
    @State private var player: AVPlayer?
    @State private var ended: End = .none
    @State private var left = 3
    @State private var started = false

    private enum End { case none, next, last }

    private var list: [(String, String)] { name == "soi-intro" ? [soiVideos[0]] : Array(soiVideos.dropFirst()) }

    var body: some View {
        let it = list[min(k, list.count - 1)]
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(list.count > 1 ? "\(k + 1) of \(list.count) · \(it.1)" : it.1)
                    .font(.jakarta(13.5, .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Color.soiCream)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(.white.opacity(0.12), in: .circle)
                }
                .buttonStyle(.press)
                .accessibilityLabel("Close video")
            }
            .padding(.leading, 20).padding(.trailing, 14).padding(.top, 12).padding(.bottom, 10)

            ZStack {
                Color.black
                if let player, !UITest.on {
                    VideoPlayer(player: player)
                } else {
                    Photo("photos/video/\(it.0).webp", maxPixel: 1200)
                    if !UITest.on { ProgressView().tint(Color.soiGold).controlSize(.large) }
                }
            }
            .aspectRatio(9 / 16, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 16))
            .padding(.horizontal, 12).padding(.bottom, 12)
            .frame(maxHeight: .infinity)
        }
        .overlay(alignment: .bottom) {
            if ended != .none {
                upNext.padding(.bottom, 28).transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.soiSnappy, value: ended)
        .background(Color(hex: 0x0E2530).ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            guard !started else { return }
            started = true
            k = max(0, list.firstIndex { $0.0 == name } ?? 0)
            if engine.playing { engine.pause() } // the magazine audio waits
            load(k)
        }
        .onDisappear { player?.pause() }
        .onReceive(NotificationCenter.default.publisher(for: AVPlayerItem.didPlayToEndTimeNotification).receive(on: RunLoop.main)) { n in
            guard let item = n.object as? AVPlayerItem, item === player?.currentItem else { return }
            finished()
        }
        .task(id: ended == .next ? k : -1) {
            guard ended == .next else { return }
            left = 3
            while left > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, ended == .next else { return }
                left -= 1
            }
            load(k + 1)
        }
    }

    private func load(_ i: Int) {
        k = min(max(i, 0), list.count - 1)
        ended = .none
        player?.pause()
        guard !UITest.on, let url = URL(string: "\(SOIConfig.site)/media/video/\(list[k].0).mp4") else { return }
        let p = AVPlayer(url: url)
        p.audiovisualBackgroundPlaybackPolicy = .pauses
        player = p
        p.play()
    }

    private func finished() {
        store.markVideo(list[k].0)
        if k + 1 < list.count { ended = .next } else if list.count > 1 { ended = .last }
    }

    private var upNext: some View {
        let last = ended == .last
        return VStack(spacing: 4) {
            Group {
                if last {
                    Text("That was the last guide")
                } else {
                    Text("Up next in \(Text("\(left)").foregroundStyle(Color.soiGold).fontWeight(.heavy)) s")
                }
            }
            .font(.jakarta(12.5, .semibold, relativeTo: .footnote))
            .foregroundStyle(Color.soiCream.opacity(0.75))
            Text(last ? "You’re all set" : list[min(k + 1, list.count - 1)].1)
                .font(.cita(21, relativeTo: .title3))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            HStack(spacing: 8) {
                if last {
                    pill("Close", gold: true) { dismiss() }
                    pill("Watch again") { load(0) }
                } else {
                    pill("Play now", gold: true) { load(k + 1) }
                    pill("Cancel") { ended = .none }
                }
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
        .frame(maxWidth: 380)
        .background(Color.soiTealDark.opacity(0.96), in: .rect(cornerRadius: 20))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 20)
        .padding(.horizontal, 16)
        .accessibilityElement(children: .contain)
        .onAppear { UIAccessibility.post(notification: .announcement, argument: last ? "That was the last guide" : "Up next: \(list[min(k + 1, list.count - 1)].1)") }
    }

    private func pill(_ t: String, gold: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(t)
                .font(.jakarta(13.5, .bold, relativeTo: .body))
                .foregroundStyle(gold ? Color.soiTealDark : .white)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background(gold ? Color.soiGold : .white.opacity(0.12), in: .capsule)
        }
        .buttonStyle(.press)
    }
}
