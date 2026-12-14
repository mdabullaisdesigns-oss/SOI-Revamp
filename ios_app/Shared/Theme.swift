import SwiftUI
import UIKit

// The SOI design system (CLAUDE.md, docs/design-decisions.md), used inside Apple's own components.
// Brand colours stay the same in light and dark; the surfaces and text are designed for each.
extension Color {
    static let soiTeal = Color(hex: 0x204E60)
    static let soiTealDark = Color(hex: 0x173A48)
    static let soiTealDeep = Color(hex: 0x132F3B)
    static let soiGold = Color(hex: 0xD4CC73)
    static let soiCream = Color(hex: 0xEEEEE5)
    static let soiCrimson = Color(hex: 0xEA3451) // tiny accents only
    static let soiOlive = Color(hex: 0x8A7F2E)
    static let soiGreen = Color(hex: 0x2E8B57)
    static let soiVeil = Color(hex: 0x0A1C25)

    /// app background: sheet cream by day, deep teal-black by night
    static let soiBackground = Color(light: 0xF4F2EA, dark: 0x0C1B22)
    /// cards and panels
    static let soiCard = Color(light: 0xFFFFFF, dark: 0x132A34)
    /// headings and body text
    static let soiInk = Color(light: 0x173A48, dark: 0xEEEEE5)
    /// article text
    static let soiText = Color(light: 0x1B1B1B, dark: 0xE4E3DA)
    static let soiMuted = Color(light: 0x53656D, dark: 0x9FB1B7)
    static let soiLine = Color(light: 0xE6E3D6, dark: 0x22404C)
    static let soiTrack = Color(light: 0xECE9DD, dark: 0x1D3A46)
    /// buttons and links on the surfaces: teal by day, gold by night (teal on near-black is too dim)
    static let soiAccent = Color(light: 0x204E60, dark: 0xD4CC73)
    /// text on an accent-filled button
    static let soiOnAccent = Color(light: 0xFFFFFF, dark: 0x132F3B)
    /// the "kicker" over a card title
    static let soiKicker = Color(light: 0x8A7F2E, dark: 0xD4CC73)

    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// Cita Pro for headings, Plus Jakarta Sans for the rest. Both grow and shrink with Dynamic Type,
/// relative to the system style that has the same role.
extension Font {
    static func cita(_ size: CGFloat, bold: Bool = false, italic: Bool = false, relativeTo style: Font.TextStyle = .title2) -> Font {
        let name = "CitaPro-" + (bold ? (italic ? "BoldItalic" : "Bold") : (italic ? "Italic" : "Regular"))
        return .custom(name, size: size, relativeTo: style)
    }

    static func jakarta(_ size: CGFloat, _ weight: Font.Weight = .regular, italic: Bool = false, relativeTo style: Font.TextStyle = .body) -> Font {
        let w: String
        switch weight {
        case .medium: w = "Medium"
        case .semibold: w = "SemiBold"
        case .bold: w = "Bold"
        case .heavy, .black: w = "ExtraBold"
        default: w = italic ? "" : "Regular"
        }
        let name = "PlusJakartaSans-" + w + (italic ? "Italic" : "")
        return .custom(name, size: size, relativeTo: style)
    }
}

extension View {
    /// small uppercase label over a title ("NEW · ISSUE 133"), letter-spaced as the website's kickers
    func kicker(_ size: CGFloat = 11, color: Color = .soiGold, spacing: CGFloat = 0.12) -> some View {
        self.font(.jakarta(size, .heavy, relativeTo: .caption2))
            .tracking(size * spacing)
            .foregroundStyle(color)
            .textCase(.uppercase)
    }
}

/// The springs used everywhere, so the whole app moves the same way.
extension Animation {
    static let soiSnappy = Animation.spring(response: 0.32, dampingFraction: 0.86)
    static let soiSmooth = Animation.spring(response: 0.45, dampingFraction: 0.9)
}
