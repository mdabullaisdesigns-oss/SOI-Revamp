import SwiftUI

/// Recordings kept on this phone: how much space they take, open or remove each one, or remove them all.
struct DownloadsView: View {
    @Environment(Downloads.self) private var downloads
    @Environment(Router.self) private var router
    @State private var askAll = false

    var body: some View {
        let l = downloads.all
        List {
            Section {
                Text(l.isEmpty
                     ? "Every issue’s text is already on this phone. Recordings you download play without internet."
                     : "\(l.count) recording\(l.count == 1 ? "" : "s") · \(sizeLabel(downloads.totalBytes)) on this phone")
                    .font(.jakarta(14, relativeTo: .subheadline))
                    .foregroundStyle(Color.soiMuted)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 6, trailing: 20))
            }
            if l.isEmpty {
                Section {
                    Label {
                        Text("No recordings saved yet. Open an article and press the \(Text("download arrow").bold()) beside Speed and Sleep, or \(Text("Download all").bold()) on an issue’s Audio only tab.")
                            .font(.jakarta(14, relativeTo: .body))
                            .foregroundStyle(Color.soiInk)
                            .lineSpacing(4)
                    } icon: {
                        Image(systemName: "arrow.down.circle").foregroundStyle(Color.soiAccent)
                    }
                    .padding(.vertical, 6)
                }
            } else {
                Section {
                    ForEach(l) { s in
                        Button { router.go(.issue(slug: s.slug, article: s.article)) } label: { row(s) }
                            .buttonStyle(.plain)
                            .accessibilityElement(children: .combine)
                            .accessibilityHint("Opens the article")
                            .swipeActions {
                                Button("Remove", systemImage: "trash", role: .destructive) { remove(s) }
                            }
                            .accessibilityAction(named: "Remove from this phone") { remove(s) }
                    }
                } footer: {
                    Text("Swipe left on a recording to remove it.")
                        .font(.jakarta(12, relativeTo: .caption))
                }
                Section {
                    Button("Remove all recordings", role: .destructive) { askAll = true }
                        .font(.jakarta(15, .bold, relativeTo: .body))
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.soiBackground)
        .navigationTitle("Downloads")
        .navigationBarTitleDisplayMode(.large)
        .confirmationDialog("Remove all recordings?", isPresented: $askAll, titleVisibility: .visible) {
            Button("Remove all", role: .destructive) {
                downloads.removeAll()
                router.say("All recordings removed")
            }
            Button("Keep them", role: .cancel) {}
        } message: {
            Text("This frees \(sizeLabel(downloads.totalBytes)). The articles stay; their recordings play with internet again.")
        }
    }

    private func row(_ s: SavedAudio) -> some View {
        HStack(spacing: 12) {
            Cover(slug: s.slug, period: s.period, width: 40, radius: 3, shadow: false)
            VStack(alignment: .leading, spacing: 4) {
                Text(s.title)
                    .font(.cita(16.5, relativeTo: .headline))
                    .foregroundStyle(Color.soiInk)
                    .lineLimit(2)
                Text("\(s.period) · \(sizeLabel(s.bytes))")
                    .font(.jakarta(12.5, relativeTo: .caption))
                    .foregroundStyle(Color.soiMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(.rect)
    }

    private func remove(_ s: SavedAudio) {
        withAnimation { downloads.remove(URL(string: s.url)) }
        router.say("Removed from this phone")
    }
}
