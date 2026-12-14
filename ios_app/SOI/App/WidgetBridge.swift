import Foundation
import UIKit
import WidgetKit

/// Writes what the widgets and the control show: a week of quotes, what is playing, the latest issue
/// and the reading streak, with small JPEG copies of their pictures and the two brand fonts in the App
/// Group. Called when the app starts, when playing starts or stops, and when the app goes to the background.
@MainActor
enum WidgetBridge {
    private static var last: WidgetSnapshot?

    static func update() async {
        guard let content = AppHub.content, let store = AppHub.store else { return }
        await content.load()
        let (snap, files) = make(content: content, store: store, engine: AppHub.engine)
        await prepareFiles(files)
        var same = last ?? WidgetStore.read()
        same?.updated = snap.updated
        guard same != snap else { return }
        last = snap
        WidgetStore.write(snap)
        WidgetCenter.shared.reloadAllTimelines()
        ControlCenter.shared.reloadControls(ofKind: "in.co.spiritofislam.app.play")
    }

    private struct Source: Sendable {
        let path: String
        let px: Int
    }

    /// the snapshot, and for each picture it names the app's own file it is made from
    private static func make(content: ContentStore, store: Store, engine: AudioEngine?) -> (WidgetSnapshot, [String: Source]) {
        var files: [String: Source] = [:]
        func pic(_ path: String?, _ px: Int) -> String? {
            guard let path else { return nil }
            let name = fileName(path)
            files[name] = Source(path: path, px: px)
            return name
        }
        var s = WidgetSnapshot()
        s.updated = Clock.now
        let cal = Calendar.current
        let today = cal.startOfDay(for: Clock.now)
        for i in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: i, to: today),
                  let q = quoteOfDay(content.quotes, now: day.addingTimeInterval(12 * 3600)) else { continue }
            let text = q.text.replacingOccurrences(of: #"^\s*["“”']+|["“”']+\s*$"#, with: "", options: .regularExpression)
            let issue = (q.number.map { "Issue \($0) · " } ?? "") + q.period
            s.quotes.append(.init(day: day, text: text,
                                  by: q.hadith == "saying" ? "Prophet Muhammad ﷺ" : q.by,
                                  source: q.articleTitle.isEmpty ? issue : "\(q.articleTitle) · \(issue)",
                                  saying: q.hadith == "saying",
                                  photo: pic(quotePhoto(q, photos: content.quotePhotos), 1100),
                                  slug: q.slug, article: q.articleID))
        }
        if let l = content.latest {
            s.latest = .init(slug: l.slug, number: l.number, period: l.period,
                             lead: l.arts.first?.title ?? "", cover: pic(l.cover, 500),
                             photo: pic(PhotoPicker().path("widget-latest", small: true), 700))
        }
        if let e = engine, let t = e.track {
            s.listening = .init(slug: t.slug, id: t.id, title: t.title, kicker: t.kicker, issue: t.issueLong,
                                fraction: e.fraction, minutesLeft: e.minutesLeft, playing: e.playing, cover: pic(t.cover, 400))
        } else if let n = store.now, let info = content.issue(n.slug) {
            let frac = n.dur > 0 ? min(1, n.t / n.dur) : store.frac(n.slug, n.id)
            s.listening = .init(slug: n.slug, id: n.id, title: n.title, kicker: "",
                                issue: (info.number.map { "Issue \($0) · " } ?? "") + info.period,
                                fraction: frac, minutesLeft: n.dur > 0 ? max(1, Int(((n.dur - n.t) / 60).rounded())) : 0,
                                playing: false, cover: pic(info.cover, 400))
        }
        s.streak = store.streak
        s.week = Array(store.lastTwoWeeks.suffix(7))
        s.gems = store.gems
        return (s, files)
    }

    /// "photos/n/n05-s.webp" -> "photos-n-n05-s.jpg"
    private static func fileName(_ path: String) -> String {
        path.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: #"\.[a-z]+$"#, with: ".jpg", options: .regularExpression)
    }

    /// the pictures the snapshot names, made once from the app's own photos and covers, and the fonts
    private static func prepareFiles(_ files: [String: Source]) async {
        let list = files.map { (src: Bundled.url($0.value.path), name: $0.key, px: $0.value.px) }
        let folder = WidgetStore.folder
        await Task.detached(priority: .utility) {
            let fm = FileManager.default
            for w in list {
                let out = folder.appending(path: w.name)
                if fm.fileExists(atPath: out.path(percentEncoded: false)) { continue }
                if let img = ImageLoader.decode(w.src, maxPixel: w.px), let data = img.jpegData(compressionQuality: 0.82) {
                    try? data.write(to: out, options: .atomic)
                }
            }
            let fonts = folder.appending(path: "fonts", directoryHint: .isDirectory)
            try? fm.createDirectory(at: fonts, withIntermediateDirectories: true)
            for f in WidgetStore.fonts {
                let out = fonts.appending(path: f)
                let parts = f.split(separator: ".")
                if fm.fileExists(atPath: out.path(percentEncoded: false)) { continue }
                if let src = Bundle.main.url(forResource: String(parts[0]), withExtension: String(parts[1])) {
                    try? fm.copyItem(at: src, to: out)
                }
            }
        }.value
    }
}
