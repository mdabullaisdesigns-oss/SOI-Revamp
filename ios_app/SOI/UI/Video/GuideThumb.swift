import SwiftUI

/// The covers of the four "How to use SOI" videos: each shows, in a small drawing of the app, what its video
/// teaches (read-along, saving for offline, quizzes, sharing). Drawn in code, so they stay sharp at any size.
struct GuideThumb: View {
    let name: String

    private var colors: [Color] {
        switch name {
        case "guide-1-read-along": [Color.soiTeal, Color.soiTealDeep]
        case "guide-2-offline": [Color(hex: 0x285B52), Color(hex: 0x14332E)]
        case "guide-3-quizzes": [Color(hex: 0x3A4F6B), Color(hex: 0x1C2A3D)]
        case "guide-4-share": [Color(hex: 0x5A4E2A), Color(hex: 0x2B2513)]
        default: [Color.soiTeal, Color.soiTealDeep]
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color.soiGold.opacity(0.16), Color.soiGold.opacity(0)], center: .center, startRadius: 0, endRadius: 110)
                .frame(height: 200)
                .padding(.top, 10)
            scene
                .padding(.horizontal, 16)
                .padding(.top, 48)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private var scene: some View {
        switch name {
        case "guide-1-read-along": readAlong
        case "guide-2-offline": offline
        case "guide-3-quizzes": quiz
        default: share
        }
    }

    private func card<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 0) { c() }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0xFBFAF6), in: .rect(cornerRadius: 12))
            .shadow(color: .black.opacity(0.35), radius: 9, y: 8)
    }

    private func line(_ w: CGFloat, _ c: Color = Color(hex: 0xD9D6C8), h: CGFloat = 5) -> some View {
        Capsule().fill(c).frame(width: w, height: h).padding(.bottom, 5)
    }

    private func badge(_ symbol: String, size: CGFloat = 34) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.4, weight: .bold))
            .foregroundStyle(Color.soiTeal)
            .frame(width: size, height: size)
            .background(Color.soiGold, in: .circle)
            .shadow(color: .black.opacity(0.35), radius: 5, y: 4)
    }

    private var readAlong: some View {
        card {
            line(54, Color.soiOlive.opacity(0.55), h: 4).padding(.bottom, 3)
            line(84, Color.soiTealDark, h: 7).padding(.bottom, 4)
            line(96)
            VStack(alignment: .leading, spacing: 0) {
                line(88, Color.soiTealDark)
                line(60, Color.soiTealDark)
            }
            .padding(.horizontal, 3).padding(.top, 2)
            .background(Color.soiGold.opacity(0.55), in: .rect(cornerRadius: 4))
            .padding(.bottom, 5)
            line(92)
            line(70)
        }
        .overlay(alignment: .bottomTrailing) { badge("play.fill").offset(x: 6, y: 14) }
    }

    private var offline: some View {
        card {
            ForEach(0..<3, id: \.self) { i in
                HStack(spacing: 7) {
                    RoundedRectangle(cornerRadius: 2).fill(Color.soiTeal.opacity(0.7)).frame(width: 14, height: 19)
                    VStack(alignment: .leading, spacing: 0) {
                        line(60, Color.soiTealDark)
                        line(36, h: 4)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: i == 0 ? "checkmark" : "arrow.down")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(i == 0 ? .white : Color.soiTealDark)
                        .frame(width: 20, height: 20)
                        .background(i == 0 ? Color.soiGreen : Color(hex: 0xEDEBE1), in: .circle)
                }
                .padding(.vertical, 4)
            }
        }
        .overlay(alignment: .bottomTrailing) { badge("arrow.down").offset(x: 6, y: 16) }
    }

    private var quiz: some View {
        card {
            line(90, Color.soiTealDark, h: 6)
            line(62, Color.soiTealDark, h: 6)
            ForEach(0..<3, id: \.self) { i in
                let right = i == 1
                HStack {
                    line(right ? 50 : 42, right ? .white : Color(hex: 0xCFCBBB), h: 4).padding(.bottom, -5)
                    Spacer(minLength: 0)
                    if right { Image(systemName: "checkmark").font(.system(size: 8, weight: .heavy)).foregroundStyle(.white) }
                }
                .padding(.horizontal, 6)
                .frame(height: 17)
                .background(right ? Color.soiGreen : .white, in: .capsule)
                .overlay(Capsule().strokeBorder(right ? Color.soiGreen : Color(hex: 0xDDDACB)))
                .padding(.top, 5)
            }
        }
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 4) {
                Image(systemName: "diamond.fill").font(.system(size: 10, weight: .bold))
                Text("+10").font(.jakarta(11, .heavy))
            }
            .foregroundStyle(Color.soiTeal)
            .padding(.leading, 8).padding(.trailing, 10).padding(.vertical, 5)
            .background(Color.soiGold, in: .capsule)
            .shadow(color: .black.opacity(0.35), radius: 5, y: 4)
            .offset(x: 8, y: -14)
        }
    }

    private var share: some View {
        card {
            RoundedRectangle(cornerRadius: 6)
                .fill(LinearGradient(colors: [Color(hex: 0x6E8C7A), Color(hex: 0x2F5560)], startPoint: .leading, endPoint: .trailing))
                .frame(height: 34)
                .padding(.bottom, 7)
            line(80, Color.soiTealDark, h: 6)
            line(94)
            line(64)
            HStack(spacing: 5) {
                ForEach([Color(hex: 0x3E9E6E), Color(hex: 0x4A7FB0), Color.soiOlive], id: \.self) { c in
                    Circle().fill(c).frame(width: 22, height: 22).overlay(Circle().strokeBorder(.white, lineWidth: 2))
                }
            }
            .padding(.top, 4)
        }
        .overlay(alignment: .bottomTrailing) { badge("square.and.arrow.up").offset(x: 6, y: 14) }
    }
}
