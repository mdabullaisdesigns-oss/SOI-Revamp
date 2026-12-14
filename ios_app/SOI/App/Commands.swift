import SwiftUI

/// Keyboard shortcuts for iPad with a keyboard (hold ⌘ to see them) and the iPad menu bar:
/// the four sections, search, the latest issue, quotes, and the player.
struct SOICommands: Commands {
    var body: some Commands {
        CommandMenu("Go") {
            ForEach(Array(AppTab.allCases.enumerated()), id: \.offset) { i, t in
                Button(t.title) { AppHub.router?.show(t) }
                    .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")), modifiers: .command)
            }
            Divider()
            Button("Search") { AppHub.router?.jump(.search) }
                .keyboardShortcut("f", modifiers: .command)
            Button("Latest Issue") {
                if let l = AppHub.content?.latest { AppHub.router?.jump(.issue(slug: l.slug)) }
            }
            .keyboardShortcut("l", modifiers: [.command, .shift])
            Button("Quotes") { AppHub.router?.jump(.quotes()) }
                .keyboardShortcut("q", modifiers: [.command, .shift])
            Button("Topics") { AppHub.router?.jump(.topics()) }
                .keyboardShortcut("t", modifiers: [.command, .shift])
        }
        CommandMenu("Listen") {
            Button("Play or Pause") { Task { await AppHub.toggle() } }
                .keyboardShortcut("p", modifiers: [.command, .option])
            Button("Back 15 Seconds") { AppHub.engine?.skip(-15) }
                .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
            Button("Forward 15 Seconds") { AppHub.engine?.skip(15) }
                .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
            Button("Next Article") { AppHub.engine?.next() }
                .keyboardShortcut(.rightArrow, modifiers: [.command, .option, .shift])
            Divider()
            Button("Open Player") { if AppHub.engine?.track != nil { AppHub.engine?.playerOpen = true } }
                .keyboardShortcut("o", modifiers: [.command, .option])
        }
    }
}
