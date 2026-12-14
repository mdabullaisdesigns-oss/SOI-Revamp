import Foundation

/// "4:05" (and "1:02:05" past an hour)
func mmss(_ seconds: Double) -> String {
    let s = seconds.isFinite && seconds > 0 ? Int(seconds) : 0
    let h = s / 3600, m = (s % 3600) / 60, r = s % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, r) : String(format: "%d:%02d", m, r)
}

/// "Saturday 12 December"
func longDate(_ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_GB")
    f.dateFormat = "EEEE d MMMM"
    return f.string(from: d)
}

/// Time of day for the sky on Home: night < 5, dawn < 12, day < 17, evening < 20, night.
enum TimeOfDay: Sendable {
    case dawn, day, eve, night

    init(_ d: Date) {
        let h = Calendar.current.component(.hour, from: d)
        self = h < 5 ? .night : h < 12 ? .dawn : h < 17 ? .day : h < 20 ? .eve : .night
    }

    var greeting: String {
        switch self {
        case .dawn: "Good morning"
        case .day: "Good afternoon"
        case .eve: "Good evening"
        case .night: "Good night"
        }
    }

    var isDark: Bool { self == .eve || self == .night }
}
