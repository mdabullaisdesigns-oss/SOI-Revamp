import Foundation
import UIKit
import CoreText
import ImageIO

// What the app hands its widgets and its Control Center control. The app writes one small snapshot into
// the App Group (WidgetBridge in the app), with small pictures beside it; the widgets only ever read it.
// This file is built into both the app and the widget extension.

let soiAppGroup = "group.in.co.spiritofislam.app"

struct WidgetSnapshot: Codable, Sendable, Equatable {
    /// the quote shown on one day: the same quote the app's Home and the website show that day
    struct DayQuote: Codable, Sendable, Equatable, Hashable {
        var day: Date
        var text: String
        /// "Prophet Muhammad ﷺ" for a saying of the Prophet, otherwise the writer
        var by: String
        /// "Issue 133 · November–December 2026"
        var source: String
        var saying: Bool
        /// picture file in the widget folder
        var photo: String?
        var slug: String
        var article: String
    }

    struct Listening: Codable, Sendable, Equatable {
        var slug: String
        var id: String
        var title: String
        var kicker: String
        /// "Issue 133 · November–December 2026"
        var issue: String
        var fraction: Double
        var minutesLeft: Int
        var playing: Bool
        var cover: String?
    }

    struct Latest: Codable, Sendable, Equatable {
        var slug: String
        var number: Int?
        var period: String
        var lead: String
        var cover: String?
        var photo: String?
    }

    var quotes: [DayQuote] = []
    var listening: Listening?
    var latest: Latest?
    var streak = 0
    /// the last seven days, oldest first, today last: true where something was read or heard
    var week: [Bool] = Array(repeating: false, count: 7)
    var gems = 0
    var updated = Date.distantPast

    /// the quote for the day that holds `date` (the newest one before it when the app has not been opened for a while)
    func quote(at date: Date) -> DayQuote? {
        quotes.last(where: { $0.day <= date }) ?? quotes.first
    }
}

/// Reading and writing the snapshot, its pictures and the fonts the widgets use.
enum WidgetStore {
    static let key = "soiWidgetSnapshot"
    static let fonts = ["CitaPro-Regular.otf", "CitaPro-Bold.otf", "CitaPro-Italic.otf",
                        "PlusJakartaSans-Regular.ttf", "PlusJakartaSans-SemiBold.ttf", "PlusJakartaSans-Bold.ttf",
                        "PlusJakartaSans-ExtraBold.ttf"]

    static var defaults: UserDefaults { UserDefaults(suiteName: soiAppGroup) ?? .standard }

    /// the shared folder (Caches when the App Group is not there, as in an unsigned simulator build)
    static var folder: URL {
        let base = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: soiAppGroup)
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let f = base.appending(path: "widget", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true)
        return f
    }

    static func read() -> WidgetSnapshot? {
        guard let d = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: d)
    }

    static func write(_ s: WidgetSnapshot) {
        guard let d = try? JSONEncoder().encode(s) else { return }
        defaults.set(d, forKey: key)
    }

    /// a picture from the widget folder, decoded at the size it is shown (widgets have little memory)
    static func image(_ name: String?, maxPixel: Int = 900) -> UIImage? {
        guard let name, !name.isEmpty else { return nil }
        let url = folder.appending(path: name)
        guard let src = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }

    /// Cita Pro and Plus Jakarta Sans for the widget extension, from the copies the app keeps in the shared folder
    static func registerFonts() {
        let dir = folder.appending(path: "fonts", directoryHint: .isDirectory)
        for f in fonts {
            let url = dir.appending(path: f)
            if FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }

    /// what the widget gallery shows before the app has written anything
    static let sample = WidgetSnapshot(
        quotes: [.init(day: .distantPast,
                       text: "Patience is the key to success. Those who are patient will find a way out of every difficulty.",
                       by: "Maulana Wahiduddin Khan", source: "Spirit of Islam", saying: false, photo: nil, slug: "", article: "")],
        listening: .init(slug: "", id: "", title: "The Spirit of Patience", kicker: "Reflection",
                         issue: "Spirit of Islam", fraction: 0.38, minutesLeft: 9, playing: false, cover: nil),
        latest: .init(slug: "", number: nil, period: "", lead: "", cover: nil, photo: nil),
        streak: 5, week: [true, false, true, true, true, true, true], gems: 120, updated: .distantPast)
}

/// The app's own links (soi://…), used by the widgets, the control and the notifications.
enum SOILink {
    static func issue(_ slug: String, article: String? = nil) -> URL {
        URL(string: "soi://issue/\(slug)" + (article.map { "/\($0)" } ?? ""))!
    }
    static let player = URL(string: "soi://player")!
    static let quotes = URL(string: "soi://quotes")!
    static let search = URL(string: "soi://search")!
    static let profile = URL(string: "soi://profile")!
}
