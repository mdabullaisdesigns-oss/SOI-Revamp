import Foundation

/// The owner's nature photos (site/photos/n: checked, no people). Same rules as the website and the
/// Android app: every place on a screen gets its own photo, and the same key always gets the same one.

/// JavaScript's `h = (h * 31 + c) | 0` over UTF-16 units, so the photos match the website.
func jsHash(_ s: String, seed: Int32 = 7) -> Int {
    var h = seed
    for c in s.utf16 { h = h &* 31 &+ Int32(c) }
    return Int(h.magnitude)
}

/// The twelve topics and their photos; these photos are used for nothing else.
let soiTopics: [(name: String, photo: String)] = [
    ("God", "t-god"),
    ("Knowledge & Wisdom", "n15"),
    ("Peace", "n04"),
    ("Prayer & Worship", "n47"),
    ("Hereafter", "n41"),
    ("Patience", "n05"),
    ("Gratitude", "n01"),
    ("Character", "n37"),
    ("Positive Thinking", "n49"),
    ("Quran & the Prophet", "n06"),
    ("Society & Family", "n14"),
    ("Life's Purpose", "n43"),
]

/// One picker per screen.
final class PhotoPicker {
    private static let all = (1...49).map { String(format: "n%02d", $0) }
    private var used: [String: String] = [:]

    func take(_ key: String) -> String {
        if let have = used[key] { return have }
        let taken = Set(used.values).union(soiTopics.map(\.photo))
        let start = jsHash(key) % Self.all.count
        for i in 0..<Self.all.count {
            let n = Self.all[(start + i) % Self.all.count]
            if !taken.contains(n) { used[key] = n; return n }
        }
        used[key] = Self.all[start]
        return Self.all[start]
    }

    /// bundled path of the photo for `key`; `small` is the 700 px version for cards
    func path(_ key: String, small: Bool = false) -> String { natureAsset(take(key), small: small) }
}

func natureAsset(_ name: String, small: Bool = false) -> String { "photos/n/\(name)\(small ? "-s" : "").webp" }
