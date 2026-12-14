import SwiftUI
import PDFKit

/// The printed issue as a PDF, in Apple's PDF view: pinch to zoom, page thumbnails, search and share.
/// The file is fetched once and kept in the cache folder, so it opens at once next time.
struct PDFReader: View {
    let url: String
    let title: String

    @State private var doc: PDFDocument?
    @State private var file: URL?
    @State private var failed = false
    @State private var page = 1

    var body: some View {
        ZStack {
            Color.soiBackground.ignoresSafeArea()
            if let doc {
                PDFKitView(doc: doc, page: $page)
                    .ignoresSafeArea(edges: .bottom)
                    .overlay(alignment: .bottom) {
                        Text("Page \(page) of \(doc.pageCount)")
                            .font(.jakarta(12.5, .bold, relativeTo: .caption))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(.black.opacity(0.55), in: .capsule)
                            .padding(.bottom, 20)
                            .accessibilityHidden(true)
                    }
            } else if failed {
                ContentUnavailableView {
                    Label("The PDF could not load", systemImage: "wifi.exclamationmark")
                } description: {
                    Text("Please check the connection and try again.")
                } actions: {
                    Button("Try again") { Task { await load() } }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.soiTeal)
                }
            } else {
                VStack(spacing: 14) {
                    ProgressView().controlSize(.large).tint(Color.soiAccent)
                    Text("Opening the PDF…").font(.jakarta(14, .semibold, relativeTo: .body)).foregroundStyle(Color.soiMuted)
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if let file {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: file) { Label("Share the PDF", systemImage: "square.and.arrow.up") }
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        failed = false
        guard let remote = URL(string: url) else { failed = true; return }
        let dir = URL.cachesDirectory.appending(path: "pdf", directoryHint: .isDirectory)
        let local = dir.appending(path: remote.lastPathComponent.isEmpty ? "issue.pdf" : remote.lastPathComponent)
        if let d = PDFDocument(url: local) {
            doc = d
            file = local
            return
        }
        do {
            let (tmp, response) = try await URLSession.shared.download(from: remote)
            guard (response as? HTTPURLResponse)?.statusCode ?? 200 < 400 else { throw URLError(.badServerResponse) }
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try? FileManager.default.removeItem(at: local)
            try FileManager.default.moveItem(at: tmp, to: local)
            guard let d = PDFDocument(url: local) else { throw URLError(.cannotDecodeContentData) }
            doc = d
            file = local
        } catch {
            failed = true
        }
    }
}

private struct PDFKitView: UIViewRepresentable {
    let doc: PDFDocument
    @Binding var page: Int

    func makeCoordinator() -> Coordinator { Coordinator(page: $page) }

    func makeUIView(context: Context) -> PDFView {
        let v = PDFView()
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        v.displayDirection = .vertical
        v.pageShadowsEnabled = true
        v.backgroundColor = .clear
        v.document = doc
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Coordinator.changed(_:)), name: .PDFViewPageChanged, object: v)
        return v
    }

    func updateUIView(_ v: PDFView, context: Context) {
        if v.document !== doc { v.document = doc }
    }

    @MainActor
    final class Coordinator: NSObject {
        var page: Binding<Int>
        init(page: Binding<Int>) { self.page = page }

        @objc func changed(_ n: Notification) {
            guard let v = n.object as? PDFView, let p = v.currentPage, let d = v.document else { return }
            page.wrappedValue = d.index(for: p) + 1
        }
    }
}
