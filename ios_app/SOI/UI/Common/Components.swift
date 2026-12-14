import SwiftUI

/// Buttons dip slightly when pressed, as on the website, with a light tap you can feel. On iPad the
/// pointer highlights them as it passes.
struct PressStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .hoverEffect(.automatic)
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.soiSnappy, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressStyle {
    static var press: PressStyle { PressStyle() }
    static func press(_ scale: CGFloat) -> PressStyle { PressStyle(scale: scale) }
}

/// A section heading with a link on the right ("Latest issue · All issues").
struct SectionHeader: View {
    let title: String
    var link: String?
    var top: CGFloat = 28
    var action: (() -> Void)?

    init(_ title: String, link: String? = nil, top: CGFloat = 28, action: (() -> Void)? = nil) {
        self.title = title
        self.link = link
        self.top = top
        self.action = action
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(title)
                .font(.cita(22, bold: true, relativeTo: .title2))
                .foregroundStyle(Color.soiInk)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let link, let action {
                Button(action: action) {
                    HStack(spacing: 3) {
                        Text(link).font(.jakarta(13, .bold, relativeTo: .subheadline))
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(Color.soiInk)
                    .padding(.leading, 14).padding(.trailing, 10)
                    .frame(minHeight: 36)
                    .background(Color.soiAccent.opacity(0.09), in: .capsule)
                    .overlay(Capsule().strokeBorder(Color.soiAccent.opacity(0.22)))
                }
                .buttonStyle(.press)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, top)
    }
}

/// A horizontal row of cards that runs to the screen edges and settles on a card when you let go.
struct Bleed<Item: Identifiable, Card: View>: View {
    let items: [Item]
    var spacing: CGFloat = 12
    var top: CGFloat = 12
    @ViewBuilder let card: (Item) -> Card

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: spacing) {
                ForEach(items) { card($0) }
            }
            .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .scrollClipDisabled()
        .padding(.top, top)
    }
}

/// A filled or outlined pill button ("Read & Listen", "PDF").
struct PillButton: View {
    let label: String
    var outline = false
    var height: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.jakarta(13.5, .bold, relativeTo: .subheadline))
                .foregroundStyle(outline ? Color.soiAccent : Color.soiOnAccent)
                .padding(.horizontal, 20)
                .frame(maxWidth: outline ? nil : .infinity, minHeight: height)
                .background(outline ? Color.clear : Color.soiAccent, in: .capsule)
                .overlay(Capsule().strokeBorder(outline ? Color.soiAccent : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.press)
    }
}

/// A thin rounded bar that fills to `value` (0…1).
struct ProgressLine: View {
    let value: Double
    var height: CGFloat = 4
    var track: Color = .soiTrack
    var fill: Color = .soiTeal

    var body: some View {
        Capsule().fill(track)
            .overlay(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(fill).frame(width: g.size.width * min(max(value, 0), 1))
                }
            }
            .frame(height: height)
            .accessibilityElement()
            .accessibilityValue(Text("\(Int((min(max(value, 0), 1) * 100).rounded())) percent"))
    }
}

/// The magazine logo, always with the pigeon: the dove, a thin rule, the SOI mark (site/brand).
struct SOILogo: View {
    var height: CGFloat = 36

    var body: some View {
        HStack(spacing: 9) {
            Image("Pigeon").resizable().interpolation(.high).scaledToFit().frame(height: height)
            Rectangle().fill(Color.soiCream.opacity(0.35)).frame(width: 1, height: height * 28 / 36)
            Image("SOIMark").resizable().scaledToFit().frame(height: height * 31 / 36)
        }
        .accessibilityElement()
        .accessibilityLabel("Spirit of Islam")
        .accessibilityAddTraits(.isImage)
    }
}

/// A short message at the bottom ("Saved to this device").
struct ToastView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.jakarta(14, .semibold, relativeTo: .subheadline))
            .foregroundStyle(.white)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .background(Color.soiTealDark.opacity(0.94), in: .capsule)
            .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
            .accessibilityHidden(true)
    }
}

/// A screen that comes in a later build of this app; it says so plainly instead of being empty.
struct Upcoming: View {
    let title: String
    var note = "This part of the app is being built and comes in the next test build."

    var body: some View {
        VStack(spacing: 18) {
            Image("Pigeon").renderingMode(.template).resizable().scaledToFit().frame(width: 64)
                .foregroundStyle(Color.soiAccent.opacity(0.5))
            Text(title).font(.cita(26, bold: true, relativeTo: .title)).foregroundStyle(Color.soiInk)
            Text(note).font(.jakarta(15, relativeTo: .body)).foregroundStyle(Color.soiMuted)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.soiBackground)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// An item and its place in a list, for rows of cards that need both.
struct Indexed<T>: Identifiable {
    let id: Int
    let value: T

    static func list(_ items: [T]) -> [Indexed<T>] { items.enumerated().map { Indexed(id: $0.offset, value: $0.element) } }
}
