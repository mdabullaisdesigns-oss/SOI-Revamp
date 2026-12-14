import Foundation
import Observation
import UIKit

/// One recording kept on the phone, with what the Downloads list shows.
struct SavedAudio: Codable, Hashable, Identifiable, Sendable {
    var url: String
    var slug: String
    var article: String
    var title: String
    var period: String
    var bytes: Int
    var at: Date

    var id: String { url }
}

/// Recordings saved for listening without internet.
///
/// The text of every issue ships inside the app; a recording is fetched only when someone asks for it
/// (the arrow in an article's listen card, or "Download all" on an issue's Audio only tab). Downloads run
/// in a background session, so they carry on when the app is closed, and the files live in the app's own
/// storage, so they need no permission and go away with the app.
@MainActor @Observable
final class Downloads {
    static let shared = Downloads()

    /// saved recordings by their internet address
    private(set) var done: [String: SavedAudio] = [:]
    /// recordings being fetched: address → fraction done (0–1, or -1 while the size is unknown)
    private(set) var busy: [String: Double] = [:]

    @ObservationIgnored private var pending: [String: SavedAudio] = [:]
    @ObservationIgnored private var waiting: [String: [CheckedContinuation<Bool, Never>]] = [:]
    @ObservationIgnored private var tasks: [String: URLSessionDownloadTask] = [:]
    @ObservationIgnored private var lastTick: [String: Date] = [:]
    @ObservationIgnored private let session: URLSession
    /// handed over by the system when a background session finishes while the app is asleep
    @ObservationIgnored var backgroundDone: (() -> Void)?

    nonisolated static let sessionID = "in.co.spiritofislam.app.recordings"

    nonisolated static let folder: URL = {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true))
            ?? FileManager.default.temporaryDirectory
        let d = base.appending(path: "audio", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        // backed up to iCloud would double the space they take; they can always be fetched again
        var v = URLResourceValues()
        v.isExcludedFromBackup = true
        var dir = d
        try? dir.setResourceValues(v)
        return d
    }()

    private var index: URL { Self.folder.appending(path: "index.json") }
    private var pendingFile: URL { Self.folder.appending(path: "pending.json") }

    private init() {
        let c = URLSessionConfiguration.background(withIdentifier: Self.sessionID)
        c.sessionSendsLaunchEvents = true
        c.isDiscretionary = false
        c.allowsExpensiveNetworkAccess = true
        session = URLSession(configuration: c, delegate: DownloadBridge(), delegateQueue: nil)
        guard !UITest.on else { return }
        if let d = try? Data(contentsOf: index), let l = try? JSONDecoder().decode([SavedAudio].self, from: d) {
            for s in l where FileManager.default.fileExists(atPath: Self.file(for: s.url).path(percentEncoded: false)) {
                done[s.url] = s
            }
        }
        if let d = try? Data(contentsOf: pendingFile), let l = try? JSONDecoder().decode([SavedAudio].self, from: d) {
            for s in l { pending[s.url] = s }
        }
        // pick up downloads that were still running when the app was last closed
        session.getAllTasks { list in
            let urls = list.compactMap { $0.taskDescription }
            Task { @MainActor in
                for u in urls where Downloads.shared.busy[u] == nil { Downloads.shared.busy[u] = -1 }
            }
        }
    }

    nonisolated static func file(for url: String) -> URL {
        // a stable name from the address, so the file is found again on the next launch
        let hash = url.utf8.reduce(UInt64(5381)) { ($0 &* 33) &+ UInt64($1) }
        let name = URL(string: url)?.lastPathComponent ?? ""
        let safe = name.replacing(/[^\w.\-]/, with: "_")
        return folder.appending(path: "\(String(hash, radix: 36))-\(safe.isEmpty ? "recording.mp3" : safe)")
    }

    var all: [SavedAudio] { done.values.sorted { $0.at > $1.at } }
    var totalBytes: Int { done.values.reduce(0) { $0 + $1.bytes } }

    func isSaved(_ url: URL?) -> Bool { url.map { done[$0.absoluteString] != nil } ?? false }
    func progress(_ url: URL?) -> Double? { url.flatMap { busy[$0.absoluteString] } }
    func saved(_ url: URL?) -> SavedAudio? { url.flatMap { done[$0.absoluteString] } }

    /// the file to play instead of the internet address, when the recording is on the phone
    func localFile(_ url: URL) -> URL? {
        guard done[url.absoluteString] != nil else { return nil }
        let f = Self.file(for: url.absoluteString)
        return FileManager.default.fileExists(atPath: f.path(percentEncoded: false)) ? f : nil
    }

    /// Fetches one recording. Returns true once it is saved, false when it failed or was stopped.
    @discardableResult
    func fetch(_ issue: IssueData, _ a: Article) async -> Bool {
        guard let url = a.audio else { return false }
        let key = url.absoluteString
        if done[key] != nil { return true }
        if UITest.on { return false }
        if busy[key] == nil {
            busy[key] = -1
            pending[key] = SavedAudio(url: key, slug: issue.slug, article: a.id, title: a.title, period: issue.period, bytes: 0, at: .now)
            savePending()
            let t = session.downloadTask(with: url)
            t.taskDescription = key
            tasks[key] = t
            t.resume()
        }
        return await withCheckedContinuation { c in waiting[key, default: []].append(c) }
    }

    func cancel(_ url: URL?) {
        guard let key = url?.absoluteString else { return }
        tasks[key]?.cancel()
        if tasks[key] == nil {
            session.getAllTasks { list in list.filter { $0.taskDescription == key }.forEach { $0.cancel() } }
        }
        finish(key, ok: false)
    }

    func remove(_ url: URL?) {
        guard let key = url?.absoluteString else { return }
        try? FileManager.default.removeItem(at: Self.file(for: key))
        done[key] = nil
        saveIndex()
    }

    func removeAll() {
        for k in done.keys { try? FileManager.default.removeItem(at: Self.file(for: k)) }
        done = [:]
        saveIndex()
    }

    /// for screenshots: show recordings as saved without touching storage
    func pretend(_ l: [SavedAudio], busy b: [String: Double] = [:]) {
        for s in l { done[s.url] = s }
        busy.merge(b) { $1 }
    }

    // MARK: from the background session

    fileprivate func tick(_ key: String, _ f: Double) {
        guard busy[key] != nil else { return }
        // the list redraws at most a few times a second
        let now = Date.now
        if let last = lastTick[key], now.timeIntervalSince(last) < 0.25, f < 1 { return }
        lastTick[key] = now
        busy[key] = f
    }

    fileprivate func finish(_ key: String, ok: Bool, bytes: Int = 0) {
        if ok, var s = pending[key] {
            s.bytes = bytes
            s.at = .now
            done[key] = s
            saveIndex()
        }
        busy[key] = nil
        tasks[key] = nil
        lastTick[key] = nil
        pending[key] = nil
        savePending()
        for c in waiting.removeValue(forKey: key) ?? [] { c.resume(returning: ok && done[key] != nil) }
    }

    fileprivate func allEventsDone() {
        backgroundDone?()
        backgroundDone = nil
    }

    private func saveIndex() {
        if let d = try? JSONEncoder().encode(Array(done.values)) { try? d.write(to: index, options: .atomic) }
    }

    private func savePending() {
        if let d = try? JSONEncoder().encode(Array(pending.values)) { try? d.write(to: pendingFile, options: .atomic) }
    }
}

/// Hears from the background session on its own queue and passes the news to `Downloads` on the main actor.
private final class DownloadBridge: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let key = downloadTask.taskDescription else { return }
        let f = totalBytesExpectedToWrite > 0 ? Double(totalBytesWritten) / Double(totalBytesExpectedToWrite) : -1
        Task { @MainActor in Downloads.shared.tick(key, f) }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let key = downloadTask.taskDescription else { return }
        let code = (downloadTask.response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else {
            Task { @MainActor in Downloads.shared.finish(key, ok: false) }
            return
        }
        // the file at `location` is gone once this returns, so it moves now
        let dest = Downloads.file(for: key)
        try? FileManager.default.removeItem(at: dest)
        do {
            try FileManager.default.moveItem(at: location, to: dest)
            let size = (try? dest.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            Task { @MainActor in Downloads.shared.finish(key, ok: true, bytes: size) }
        } catch {
            Task { @MainActor in Downloads.shared.finish(key, ok: false) }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        guard error != nil, let key = task.taskDescription else { return }
        Task { @MainActor in Downloads.shared.finish(key, ok: false) }
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        Task { @MainActor in Downloads.shared.allEventsDone() }
    }
}

/// "6.2 MB"
func sizeLabel(_ bytes: Int) -> String {
    ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
}
