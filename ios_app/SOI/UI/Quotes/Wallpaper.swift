import SwiftUI
import Photos

// "Save as wallpaper": iOS does not let an app change the wallpaper, so a quote becomes a picture the
// size of this iPhone's screen, saved to Photos; the person picks it in Settings, or an automation sets it
// with the "Get today's quote wallpaper" Shortcuts action. The words sit below the Lock Screen clock.

/// the wallpaper picture: a nature photo, the quote, and the pigeon at the bottom
struct WallpaperView: View {
    let quote: Quote
    let photo: UIImage?
    let size: CGSize

    var body: some View {
        let t = quote.text.replacingOccurrences(of: #"^\s*["“”']+|["“”']+\s*$"#, with: "", options: .regularExpression)
        let w = size.width
        let fs: CGFloat = t.count > 160 ? w * 0.058 : t.count > 90 ? w * 0.066 : w * 0.078
        ZStack {
            Color.soiTealDeep
            if let photo {
                Image(uiImage: photo).resizable().scaledToFill().frame(width: size.width, height: size.height).clipped()
            }
            LinearGradient(stops: [.init(color: .black.opacity(0.1), location: 0),
                                   .init(color: .black.opacity(0.45), location: 0.4),
                                   .init(color: .black.opacity(0.62), location: 1)],
                           startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: w * 0.035) {
                // the Lock Screen's date and clock sit in the top third
                Spacer().frame(height: size.height * 0.36)
                Image(systemName: "quote.opening").font(.system(size: w * 0.08, weight: .light)).foregroundStyle(Color.soiGold)
                Text(t)
                    .font(.cita(fs, relativeTo: .title))
                    .lineSpacing(fs * 0.28)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                if quote.hadith == "saying" {
                    Text("— Prophet Muhammad ﷺ" + (quote.ref.isEmpty ? "" : " (\(quote.ref))"))
                        .font(.jakarta(w * 0.036, .bold, relativeTo: .footnote)).foregroundStyle(Color.soiGold)
                } else if !quote.by.isEmpty {
                    Text("— " + quote.by).font(.jakarta(w * 0.036, .bold, relativeTo: .footnote)).foregroundStyle(Color.soiGold)
                }
                Spacer(minLength: 0)
                HStack(spacing: w * 0.022) {
                    Image("Pigeon").resizable().scaledToFit().frame(width: w * 0.06, height: w * 0.06)
                    Text("SPIRIT OF ISLAM").font(.jakarta(w * 0.026, .heavy, relativeTo: .caption2)).tracking(w * 0.004)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, size.height * 0.12)
            }
            .shadow(color: .black.opacity(0.4), radius: 8, y: 2)
            .padding(.horizontal, w * 0.09)
        }
        .frame(width: size.width, height: size.height)
    }
}

@MainActor
enum Wallpaper {
    /// this device's screen in points, and its scale
    static var screen: (size: CGSize, scale: CGFloat) {
        let s = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.screen }.first
        return (s?.bounds.size ?? CGSize(width: 402, height: 874), s?.scale ?? 3)
    }

    static func image(_ q: Quote, photo: String?) -> UIImage? {
        let (size, scale) = screen
        let px = Int(max(size.width, size.height) * scale)
        let img = photo.flatMap { ImageLoader.decode(Bundled.url($0), maxPixel: px) }
        let r = ImageRenderer(content: WallpaperView(quote: q, photo: img, size: size).environment(\.colorScheme, .dark))
        r.scale = scale
        return r.uiImage
    }

    static func png(_ q: Quote, photo: String?) -> Data? { image(q, photo: photo)?.pngData() }

    /// adds the picture to Photos (asking only to add, never to read); false when it was not allowed
    static func save(_ image: UIImage) async -> Bool {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited, let data = image.jpegData(compressionQuality: 0.94) else { return false }
        do {
            try await add(data)
            return true
        } catch {
            return false
        }
    }

    /// away from the main actor: Photos runs the change on its own queue
    nonisolated private static func add(_ data: Data) async throws {
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
        }
    }
}

/// what "Wallpaper" on a quote opens: the picture as it will look, then Save to Photos
struct WallpaperSheet: View {
    let quote: Quote
    let photo: String?
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var saving = false
    @State private var saved = false
    @State private var denied = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Group {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFit()
                            .clipShape(.rect(cornerRadius: 28))
                            .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(.white.opacity(0.18), lineWidth: 1))
                            .shadow(color: .black.opacity(0.4), radius: 20, y: 12)
                            .overlay(alignment: .top) { lockClock }
                            .accessibilityLabel("Wallpaper preview: \(quote.text)")
                    } else {
                        ProgressView().tint(.white).frame(maxHeight: .infinity)
                    }
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, 40)

                Text(denied ? "Spirit of Islam can't add to your photos. You can allow it in Settings › Privacy & Security › Photos."
                     : "Saved to Photos, then pick it in Settings › Wallpaper. It's sized for this iPhone.")
                    .font(.jakarta(13, relativeTo: .footnote))
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)

                Button {
                    Task { await save() }
                } label: {
                    Label(saved ? "Saved to Photos" : "Save to Photos", systemImage: saved ? "checkmark" : "square.and.arrow.down")
                        .font(.jakarta(16, .bold, relativeTo: .headline))
                        .foregroundStyle(Color.soiTealDark)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Color.soiGold, in: .capsule)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.press)
                .disabled(image == nil || saving || saved)
                .padding(.horizontal, 24)
                .sensoryFeedback(.success, trigger: saved)
            }
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.soiTealDeep.ignoresSafeArea())
            .navigationTitle("Wallpaper")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
                if let image {
                    ToolbarItem(placement: .topBarTrailing) {
                        ShareLink(item: Image(uiImage: image), preview: SharePreview("Spirit of Islam quote", image: Image(uiImage: image)))
                    }
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .task { image = Wallpaper.image(quote, photo: photo) }
    }

    /// a hint of the Lock Screen clock, so the space left for it makes sense
    private var lockClock: some View {
        Text(Clock.now, format: .dateTime.hour(.defaultDigits(amPM: .omitted)).minute())
            .font(.system(size: 44, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.9))
            .padding(.top, 34)
            .accessibilityHidden(true)
    }

    private func save() async {
        guard let image else { return }
        saving = true
        let ok = await Wallpaper.save(image)
        saving = false
        if ok {
            withAnimation(.soiSnappy) { saved = true }
            router.say("Saved to Photos")
        } else {
            denied = true
        }
    }
}
