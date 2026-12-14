import SwiftUI
import UIKit
import ImageIO

/// Decodes bundled pictures off the main thread, at the size they are shown, and keeps them in memory.
/// WebP decodes natively. Scrolling never waits for a picture.
enum ImageLoader {
    private final class Box: @unchecked Sendable {
        let cache = NSCache<NSString, UIImage>()
        init() { cache.totalCostLimit = 120 * 1024 * 1024 }
    }

    private static let box = Box()

    static func cached(_ path: String, maxPixel: Int) -> UIImage? {
        box.cache.object(forKey: key(path, maxPixel))
    }

    static func load(_ path: String, maxPixel: Int) async -> UIImage? {
        if let i = cached(path, maxPixel: maxPixel) { return i }
        let url = Bundled.url(path)
        let made: UIImage? = await Task.detached(priority: .userInitiated) {
            decode(url, maxPixel: maxPixel)
        }.value
        if let made {
            let cost = Int(made.size.width * made.size.height * made.scale * made.scale * 4)
            box.cache.setObject(made, forKey: key(path, maxPixel), cost: cost)
        }
        return made
    }

    private static func key(_ path: String, _ px: Int) -> NSString { "\(path)@\(px)" as NSString }

    nonisolated static func decode(_ url: URL, maxPixel: Int) -> UIImage? {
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

    static func exists(_ path: String) -> Bool { FileManager.default.fileExists(atPath: Bundled.url(path).path(percentEncoded: false)) }
}

/// A bundled picture that fills the space it is given (cropped to fit); a soft teal block until it is ready.
struct Photo: View {
    let path: String
    var maxPixel: Int = 900
    var zoom: CGFloat = 1
    /// the point that stays in place when zoomed in
    var anchor: UnitPoint = .center

    @State private var image: UIImage?

    init(_ path: String, maxPixel: Int = 900, zoom: CGFloat = 1, anchor: UnitPoint = .center) {
        self.path = path
        self.maxPixel = maxPixel
        self.zoom = zoom
        self.anchor = anchor
        _image = State(initialValue: ImageLoader.cached(path, maxPixel: maxPixel))
    }

    var body: some View {
        Rectangle()
            .fill(Color.soiTeal)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .scaleEffect(zoom, anchor: anchor)
                        .transition(.opacity)
                }
            }
            .clipped()
            .accessibilityHidden(true)
            .task(id: path) {
                guard image == nil else { return }
                let i = await ImageLoader.load(path, maxPixel: maxPixel)
                withAnimation(.easeOut(duration: 0.25)) { image = i }
            }
    }
}

/// The dark wash over a photo so white text reads on it: clear down to `from`, then `opacity` at the bottom.
struct Veil: View {
    var from: CGFloat = 0.35
    var opacity: Double = 0.82
    var color: Color = .soiVeil

    var body: some View {
        LinearGradient(stops: [
            .init(color: color.opacity(0), location: 0),
            .init(color: color.opacity(0), location: from),
            .init(color: color.opacity(opacity), location: 1),
        ], startPoint: .top, endPoint: .bottom)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// An issue's magazine cover, with the website's fallback block when there is none.
struct Cover: View {
    let slug: String
    var period: String = ""
    var width: CGFloat = 64
    var radius: CGFloat = 4
    var shadow = true

    var body: some View {
        let path = "covers/\(slug).webp"
        ZStack {
            if ImageLoader.exists(path) {
                Photo(path, maxPixel: Int(width * 3))
            } else {
                Color.soiTeal
                VStack(spacing: 4) {
                    Text("Spirit of Islam").font(.cita(width / 6.5, bold: true)).foregroundStyle(.white)
                    Text(period).font(.jakarta(width / 9)).foregroundStyle(Color.soiGold)
                }
                .multilineTextAlignment(.center)
                .padding(6)
            }
        }
        .frame(width: width, height: width * 1.414)
        .clipShape(.rect(cornerRadius: radius))
        .shadow(color: .black.opacity(shadow ? 0.28 : 0), radius: 7, y: 6)
        .accessibilityHidden(true)
    }
}
