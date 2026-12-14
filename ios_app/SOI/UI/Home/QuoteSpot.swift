import SwiftUI
import UIKit

/// Quote of the day: the same quote the website shows today (quoteOfDay() in site/site.js).
func quoteOfDay(_ all: [Quote], now: Date) -> Quote? {
    let p = all.filter { $0.text.utf16.count < 220 }
    guard !p.isEmpty else { return nil }
    let off = Double(TimeZone.current.secondsFromGMT(for: now))
    let day = Int(floor(now.timeIntervalSince1970 / 86400 + off / 86400))
    return p[((day * 7919) % p.count + p.count) % p.count]
}

/// the photo behind a quote: the same one on the website, the apps and the shared picture
func quotePhoto(_ q: Quote, photos: [String]) -> String? {
    guard !photos.isEmpty else { return nil }
    return Bundled.path(forWeb: photos[jsHash("\(q.slug)\(q.articleID)\(q.text.utf16.count)", seed: 0) % photos.count])
}

struct QuoteSpot: View {
    let now: Date
    @Environment(ContentStore.self) private var content
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(ClipPlayer.self) private var clips
    @State private var shown: Quote?
    @State private var turns = 0

    var body: some View {
        if let q = shown ?? quoteOfDay(content.quotes, now: now) {
            VStack(spacing: 0) {
                SectionHeader("Quote of the day", link: "All quotes") { router.go(.quotes()) }
                card(q)
                    .id(q.key)
                    .transition(.opacity)
                    .padding(.horizontal, 14)
                    .padding(.top, 14)
            }
        }
    }

    private func card(_ q: Quote) -> some View {
        let photo = quotePhoto(q, photos: content.quotePhotos)
        let veil = min(max(0.3 + Double(q.text.utf16.count) / 700, 0), 0.72)
        let saved = store.hasQuote(q)
        let clipID = "quote:\(q.key)"
        let listening = clips.playing == clipID
        return VStack(alignment: .leading, spacing: 0) {
            Image(systemName: "quote.opening")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Color.soiGold)
                .padding(.top, 14)
                .accessibilityHidden(true)
            if q.hadith == "saying" || q.hadith == "has" {
                Text(q.hadith == "saying" ? "Saying of the Prophet ﷺ" : "Includes a saying of the Prophet ﷺ")
                    .font(.jakarta(11.5, .bold, relativeTo: .caption))
                    .tracking(0.7)
                    .foregroundStyle(Color.soiGold)
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(Color.soiGold.opacity(0.2), in: .capsule)
                    .overlay(Capsule().strokeBorder(Color.soiGold.opacity(0.55)))
                    .padding(.top, 8)
            }
            Text(q.text)
                .font(.cita(23.2, bold: true, relativeTo: .title2))
                .lineSpacing(5)
                .foregroundStyle(.white)
                .padding(.trailing, 48)
                .padding(.top, 8)
                .fixedSize(horizontal: false, vertical: true)
            if q.hadith == "saying" {
                (Text("— Prophet Muhammad ﷺ").font(.cita(18.4, relativeTo: .headline))
                 + Text(q.ref.isEmpty ? "" : " (\(q.ref))").font(.jakarta(12.8, relativeTo: .footnote)).foregroundStyle(.white.opacity(0.8)))
                    .foregroundStyle(.white)
                    .padding(.top, 14)
            }
            Button { router.go(.issue(slug: q.slug, article: q.articleID)) } label: {
                source(q)
                    .font(.jakarta(13.8, relativeTo: .footnote))
                    .lineSpacing(3)
                    .foregroundStyle(.white.opacity(0.82))
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(.press(0.99))
            .padding(.top, q.hadith == "saying" ? 6 : 14)
            .accessibilityHint("Opens the article")

            let buttons = actions(q, saved: saved, listening: listening, clipID: clipID)
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                GridRow { ForEach(buttons.prefix(3)) { $0 } }
                if buttons.count > 3 { GridRow { ForEach(buttons.dropFirst(3)) { $0 }; Color.clear; Color.clear } }
            }
            .padding(.top, 28)
        }
        .padding(EdgeInsets(top: 66, leading: 22, bottom: 28, trailing: 22))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                if let photo { Photo(photo, maxPixel: 1100) } else { Color.soiTeal }
                Color.black.opacity(veil)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button {
                let p = content.quotes.filter { $0.text.utf16.count < 220 }
                guard !p.isEmpty else { return }
                withAnimation(.easeInOut(duration: 0.38)) {
                    turns += 1
                    shown = p[Int.random(in: 0..<p.count)]
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 15, weight: .semibold))
                        .rotationEffect(.degrees(Double(turns) * 360))
                        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: turns)
                    Text("Another quote").font(.jakarta(13, .bold, relativeTo: .footnote))
                }
                .foregroundStyle(.white)
                .padding(.leading, 12).padding(.trailing, 14)
                .frame(minHeight: 38)
                .background(.ultraThinMaterial.opacity(0.7), in: .capsule)
                .background(Color.white.opacity(0.16), in: .capsule)
                .overlay(Capsule().strokeBorder(.white.opacity(0.3)))
                .environment(\.colorScheme, .dark)
            }
            .buttonStyle(.press)
            .accessibilityLabel("Show another quote")
            .padding(16)
        }
        .clipShape(.rect(cornerRadius: 22))
        .sensoryFeedback(.selection, trigger: turns)
    }

    private func source(_ q: Quote) -> Text {
        var t = Text("")
        if q.hadith == "saying" { t = t + Text("Quoted in ") } else if !q.by.isEmpty { t = t + Text("\(q.by) · ") }
        t = t + Text(q.articleTitle).bold().foregroundStyle(Color.soiGold)
        let n = q.number.map(String.init) ?? ""
        return t + Text(" · Issue \(n)\(q.period.isEmpty ? "" : ", \(q.period)")")
    }

    private struct Action: Identifiable, View {
        let id: String
        let symbol: String
        let label: String
        var gold = false
        var on = false
        let run: () -> Void

        var body: some View {
            Button(action: run) {
                HStack(spacing: 7) {
                    Image(systemName: symbol).font(.system(size: 15, weight: .semibold))
                    Text(label).font(.jakarta(13, .semibold, relativeTo: .footnote)).lineLimit(1).minimumScaleFactor(0.8)
                }
                .foregroundStyle(gold ? Color.soiTealDark : .white)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(gold ? Color.soiGold : on ? Color.soiTeal : .clear, in: .capsule)
                .overlay(Capsule().strokeBorder(gold ? Color.soiGold : on ? Color.soiTeal : .white.opacity(0.55), lineWidth: 1.5))
            }
            .buttonStyle(.press)
            .accessibilityLabel(label)
        }
    }

    private func actions(_ q: Quote, saved: Bool, listening: Bool, clipID: String) -> [Action] {
        var l: [Action] = []
        if !q.audio.isEmpty, let url = SOIConfig.url(q.audio) {
            l.append(Action(id: "listen", symbol: listening ? "stop.fill" : "headphones", label: listening ? "Stop" : "Listen", gold: true) {
                clips.toggle(id: clipID, url: url, from: q.a0, to: q.a1)
            })
        }
        l.append(Action(id: "share", symbol: "square.and.arrow.up", label: "Share") {
            share(q.shareText.replacingOccurrences(of: "spiritofislam.co.in", with: "https://spiritofislam.co.in/quotes/"))
        })
        l.append(Action(id: "copy", symbol: "doc.on.doc", label: "Copy") {
            UIPasteboard.general.string = q.shareText
            router.say("Copied")
        })
        l.append(Action(id: "save", symbol: saved ? "bookmark.fill" : "bookmark", label: saved ? "Saved" : "Save", on: saved) {
            let s = store.toggleQuote(q)
            router.say(s ? "Saved to this device" : "Removed from Saved")
        })
        return l
    }

    private func share(_ text: String) {
        let vc = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        guard let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let root = scene.keyWindow?.rootViewController else { return }
        var top = root
        while let p = top.presentedViewController { top = p }
        vc.popoverPresentationController?.sourceView = top.view
        vc.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
        top.present(vc, animated: true)
    }
}
