import SwiftUI

/// What is playing, in Apple's own accessory above the tab bar (as in Music and Podcasts). It shrinks
/// into the tab bar when you scroll down. Tap it for the full player; press and hold for more.
struct ListeningBar: View {
    var zoom: Namespace.ID?
    @Environment(AudioEngine.self) private var engine
    @Environment(Router.self) private var router
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        if let t = engine.track {
            let inline = placement == .inline
            HStack(spacing: inline ? 8 : 11) {
                Cover(slug: t.slug, period: t.period, width: inline ? 22 : 30, radius: 4, shadow: false)
                VStack(alignment: .leading, spacing: 1) {
                    Text(t.title)
                        .font(.jakarta(inline ? 13 : 14, .bold, relativeTo: .subheadline))
                        .foregroundStyle(Color.soiInk)
                        .lineLimit(1)
                    if !inline {
                        Text(subtitle)
                            .font(.jakarta(11.5, .medium, relativeTo: .caption))
                            .foregroundStyle(engine.countdown != nil ? Color.soiAccent : Color.soiMuted)
                            .lineLimit(1)
                            .contentTransition(.numericText())
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if engine.countdown != nil {
                    Button("Play now") { engine.playNow() }
                        .font(.jakarta(12.5, .bold, relativeTo: .caption))
                        .foregroundStyle(Color.soiAccent)
                    Button { engine.cancelCountdown() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Cancel the next article")
                } else {
                    PlayRing(size: inline ? 28 : 34)
                    if !inline, engine.nextTrack != nil {
                        Button { engine.next() } label: { Image(systemName: "forward.fill") }
                            .accessibilityLabel("Next article")
                    }
                }
            }
            .font(.system(size: 16, weight: .semibold))
            .tint(Color.soiInk)
            .foregroundStyle(Color.soiInk)
            .padding(.horizontal, inline ? 10 : 14)
            .contentShape(.rect)
            .modifier(ZoomSource(zoom: zoom))
            .onTapGesture { engine.playerOpen = true }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Now playing: \(t.title)")
            .accessibilityAction(named: "Open the player") { engine.playerOpen = true }
            .contextMenu {
                Button("Open the player", systemImage: "rectangle.expand.vertical") { engine.playerOpen = true }
                Button("Open article", systemImage: "doc.text") {
                    router.go(.issue(slug: t.slug, article: t.id))
                }
                Button("Stop and close", systemImage: "stop.circle", role: .destructive) { engine.close() }
            }
        }
    }

    private var subtitle: String {
        if let c = engine.countdown, let n = engine.nextTrack { return "Next in \(c) s · \(n.title)" }
        if engine.loading { return "Loading…" }
        if engine.error != nil { return "Could not play" }
        return engine.playing ? "Listening now · \(engine.minutesLeft) min left" : "Paused · \(engine.minutesLeft) min left"
    }
}

/// Play or pause, inside a ring that fills as the article plays.
struct PlayRing: View {
    var size: CGFloat = 34
    @Environment(AudioEngine.self) private var engine

    var body: some View {
        Button { engine.toggle() } label: {
            ZStack {
                Circle().stroke(Color.soiTrack, lineWidth: 2.5)
                Circle().trim(from: 0, to: engine.fraction)
                    .stroke(Color.soiGold, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                if engine.loading {
                    ProgressView().controlSize(.mini)
                } else {
                    Image(systemName: engine.playing ? "pause.fill" : "play.fill")
                        .font(.system(size: size * 0.38, weight: .bold))
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .frame(width: size, height: size)
        }
        .accessibilityLabel(engine.playing ? "Pause" : "Play")
        .accessibilityValue("\(Int(engine.fraction * 100)) percent")
        .sensoryFeedback(.impact(weight: .light), trigger: engine.playing)
    }
}

/// Puts the listening bar above the tab bar only while something is loaded.
struct ListeningAccessory: ViewModifier {
    var zoom: Namespace.ID?
    @Environment(AudioEngine.self) private var engine

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content.tabViewBottomAccessory(isEnabled: engine.track != nil) { ListeningBar(zoom: zoom) }
        } else if engine.track != nil {
            content.tabViewBottomAccessory { ListeningBar(zoom: zoom) }
        } else {
            content
        }
    }
}

private struct ZoomSource: ViewModifier {
    let zoom: Namespace.ID?
    @ViewBuilder
    func body(content: Content) -> some View {
        if let zoom { content.matchedTransitionSource(id: "player", in: zoom) } else { content }
    }
}
