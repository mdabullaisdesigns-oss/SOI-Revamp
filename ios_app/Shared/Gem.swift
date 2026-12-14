import SwiftUI

/// The SOI gem: a cut stone with its facets, drawn from the same 24-point outline as the website and the Android app.
/// SF Symbols has no gem (its "diamond" is a tilted square), so the app draws its own.
private extension CGRect {
    /// Maps a point of the 24 × 24 icon box onto this rectangle, centred.
    func gem(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        let s = min(width, height) / 24
        return CGPoint(x: midX + (x - 12) * s, y: midY + (y - 12) * s)
    }
}

/// The stone's outline.
struct GemOutline: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: r.gem(6.5, 3.5))
        p.addLine(to: r.gem(17.5, 3.5))
        p.addLine(to: r.gem(21.5, 9))
        p.addLine(to: r.gem(12, 20.5))
        p.addLine(to: r.gem(2.5, 9))
        p.closeSubpath()
        return p
    }
}

/// The facet lines inside the stone.
struct GemFacets: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: r.gem(2.5, 9)); p.addLine(to: r.gem(21.5, 9))
        p.move(to: r.gem(9, 3.5)); p.addLine(to: r.gem(7.5, 9)); p.addLine(to: r.gem(12, 20.5))
        p.addLine(to: r.gem(16.5, 9)); p.addLine(to: r.gem(15, 3.5))
        return p
    }
}

/// Outline and facets as one line drawing, its line width in step with its size (1.8 points at 24).
struct GemLines: Shape {
    var weight: CGFloat = 1.8
    func path(in r: CGRect) -> Path {
        var p = GemOutline().path(in: r)
        p.addPath(GemFacets().path(in: r))
        let w = weight * min(r.width, r.height) / 24
        return p.strokedPath(StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
    }
}

/// An icon that takes the place of `Image(systemName:)`: "soi.gem" and "soi.gem.fill" draw the SOI gem at the size
/// the current font gives a symbol, so it lines up with SF Symbols beside it and grows with Dynamic Type.
/// Any other name is an ordinary SF Symbol.
struct SOIGlyph: View {
    let name: String
    init(_ name: String) { self.name = name }

    var body: some View {
        switch name {
        case "soi.gem":
            Image(systemName: "square").hidden()
                .overlay { GemLines().fill(.foreground).scaleEffect(1.18) }
                .accessibilityHidden(true)
        case "soi.gem.fill":
            Image(systemName: "square.fill").hidden()
                .overlay {
                    ZStack {
                        GemOutline().fill(.foreground)
                        GemFacets().stroke(.white.opacity(0.45), style: StrokeStyle(lineWidth: 0.9, lineCap: .round, lineJoin: .round))
                    }
                    .scaleEffect(1.18)
                }
                .accessibilityHidden(true)
        default:
            Image(systemName: name)
        }
    }
}
