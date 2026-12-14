import SwiftUI
import UIKit
import TipKit

private func clean(_ t: String) -> String {
    t.replacingOccurrences(of: #"^\s*["“”']+|["“”']+\s*$"#, with: "", options: .regularExpression)
}

/// Quotes: a stack of photo cards to swipe, a random button, search, topic chips, Listen · Share · Save ·
/// Article, and the whole list underneath.
struct QuotesView: View {
    var start: String?

    @Environment(ContentStore.self) private var content
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(ClipPlayer.self) private var clips
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("soiQuotesSwiped") private var swiped = false

    @State private var all: [Quote] = []
    @State private var list: [Quote] = []
    @State private var cat = ""
    @State private var text = ""
    @State private var at = 0
    @State private var shown = 20
    @State private var drag: CGFloat = 0
    @State private var leaving = 0
    @State private var spin = 0
    @State private var wallpaper: Quote?

    var body: some View {
        let cur = list.isEmpty ? nil : list[min(at, list.count - 1)]
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 2) {
                        Text("Read · Listen · Reflect · Share")
                            .font(.jakarta(12, .semibold, relativeTo: .caption)).tracking(0.7)
                            .foregroundStyle(Color.soiGold)
                    }
                    .padding(.bottom, 12)
                    .id("top")
                    chips
                    if !text.isEmpty {
                        Text(list.isEmpty ? "No quotes with “\(text)”. Try one word, e.g. patience."
                             : "\(list.count.formatted()) quote\(list.count == 1 ? "" : "s") with “\(text)” · tap one to open it")
                            .font(.jakarta(13, .semibold, relativeTo: .footnote))
                            .foregroundStyle(.white.opacity(0.75))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16).padding(.top, 14)
                    } else {
                        stack
                            .padding(.top, 18)
                        pager.padding(.top, 14)
                        if !swiped {
                            Label("Swipe the card for the next quote", systemImage: "hand.draw")
                                .font(.jakarta(12, .semibold, relativeTo: .caption))
                                .foregroundStyle(.white.opacity(0.6))
                                .padding(.top, 10)
                        }
                        if let cur { actions(cur).padding(.top, 14) }
                        HStack(alignment: .lastTextBaseline) {
                            Text(cat.isEmpty ? "All quotes" : cat).font(.cita(22, relativeTo: .title2)).foregroundStyle(.white).accessibilityAddTraits(.isHeader)
                            Spacer()
                            Text("\(list.count.formatted()) quote\(list.count == 1 ? "" : "s")")
                                .font(.jakarta(12.5, .semibold, relativeTo: .caption)).foregroundStyle(.white.opacity(0.6))
                        }
                        .padding(EdgeInsets(top: 26, leading: 16, bottom: 10, trailing: 16))
                    }
                    LazyVStack(spacing: 12) {
                        ForEach(list.prefix(shown)) { q in
                            QuoteRow(quote: q, photo: photo(q)) { open(q, proxy: proxy) }
                        }
                        if shown < list.count {
                            Button { shown += 20 } label: {
                                Text("Show more").font(.jakarta(14, .bold, relativeTo: .body)).foregroundStyle(Color.soiTealDark)
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .background(Color.soiGold, in: .rect(cornerRadius: 14))
                            }
                            .buttonStyle(.press)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 30)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background {
            RadialGradient(colors: [Color(red: 0x2A / 255, green: 0x61 / 255, blue: 0x77 / 255), Color.soiTealDark, Color(red: 0x10 / 255, green: 0x26 / 255, blue: 0x2F / 255)],
                           center: .top, startRadius: 0, endRadius: 900)
                .ignoresSafeArea()
        }
        .environment(\.colorScheme, .dark)
        .navigationTitle("Quotes")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { random() } label: {
                    Image(systemName: "shuffle")
                        .rotationEffect(.degrees(Double(spin) * 360))
                        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: spin)
                }
                .accessibilityLabel("A random quote")
            }
        }
        .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "Search all the quotes")
        .onChange(of: text) { _, _ in apply() }
        .onDisappear { clips.stop() }
        .sensoryFeedback(.selection, trigger: at)
        .task {
            guard all.isEmpty else { return }
            all = content.quotes.filter { !$0.text.isEmpty && $0.text.count < 420 }
            apply()
            if !list.isEmpty {
                let i = start.flatMap { s in list.firstIndex { $0.text == s } }
                let day = Int(Clock.now.timeIntervalSince1970 / 86400)
                at = i ?? day % list.count
            }
        }
    }

    private func photo(_ q: Quote) -> String? { quotePhoto(q, photos: content.quotePhotos) }

    private var chips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach([""] + content.quoteTopics, id: \.self) { t in
                    Button {
                        clips.stop()
                        withAnimation(.soiSnappy) { cat = t; apply() }
                    } label: {
                        Text(t.isEmpty ? "All" : t)
                            .font(.jakarta(13, .bold, relativeTo: .footnote))
                            .foregroundStyle(cat == t ? Color.soiTealDark : .white)
                            .padding(.horizontal, 14).frame(minHeight: 34)
                            .background(cat == t ? Color.soiGold : .white.opacity(0.12), in: .capsule)
                    }
                    .buttonStyle(.press)
                    .accessibilityAddTraits(cat == t ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: the stack of cards

    private var stack: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack {
                if list.isEmpty {
                    Text("No quotes match. Try another word.")
                        .font(.jakarta(14, relativeTo: .body)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.white.opacity(0.08), in: .rect(cornerRadius: 26))
                } else {
                    ForEach([2, 1], id: \.self) { d in
                        if d < list.count {
                            let q = list[(at + d) % list.count]
                            let dd = Double(d)
                            QuoteCard(quote: q, photo: photo(q))
                                .scaleEffect(1 - dd * 0.05)
                                .rotationEffect(.degrees(dd * 2.5))
                                .offset(y: dd * -14)
                                .opacity(1 - dd * 0.25)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                    let q = list[at]
                    QuoteCard(quote: q, photo: photo(q))
                        .id(q.id)
                        .offset(x: drag)
                        .rotationEffect(.degrees(reduceMotion ? 0 : Double(drag) / 20))
                        .transition(.asymmetric(insertion: .opacity,
                                                removal: .offset(x: leaving > 0 ? -w * 1.3 : w * 1.3).combined(with: .opacity)))
                        .gesture(
                            DragGesture(minimumDistance: 12)
                                .onChanged { drag = $0.translation.width }
                                .onEnded { v in
                                    let dx = v.translation.width, vx = v.predictedEndTranslation.width - dx
                                    if abs(dx) > 70 || abs(vx) > 220 { go((dx != 0 ? dx : vx) < 0 ? 1 : -1) } else {
                                        withAnimation(.soiSnappy) { drag = 0 }
                                    }
                                }
                        )
                        .onTapGesture { go(1) }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(clean(q.text))
                        .accessibilityHint("Swipe left or right with three fingers, or use the buttons below, for another quote")
                        .accessibilityAdjustableAction { d in go(d == .increment ? 1 : -1) }
                }
            }
            .frame(width: w)
        }
        .containerRelativeFrame(.horizontal) { w, _ in min(w * 0.82, 330) }
        .frame(height: 430)
    }

    private var pager: some View {
        HStack(spacing: 0) {
            round("chevron.left", "Previous quote") { go(-1) }
            Text(list.isEmpty ? "" : "\((at + 1).formatted()) of \(list.count.formatted())")
                .font(.jakarta(12.5, .bold, relativeTo: .caption).monospacedDigit())
                .foregroundStyle(.white.opacity(0.75))
                .frame(width: 112)
                .contentTransition(.numericText())
            round("chevron.right", "Next quote") { go(1) }
        }
    }

    private func round(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(.white.opacity(0.14), in: .circle)
                .overlay(Circle().strokeBorder(.white.opacity(0.25)))
        }
        .buttonStyle(.press)
        .accessibilityLabel(label)
    }

    private func actions(_ q: Quote) -> some View {
        let clipID = "quote:\(q.key)"
        let listening = clips.playing == clipID
        let saved = store.hasQuote(q)
        return HStack(spacing: 10) {
            if !q.audio.isEmpty, let url = SOIConfig.url(q.audio) {
                act(listening ? "stop.fill" : "headphones", listening ? "Stop" : "Listen", on: listening) {
                    clips.toggle(id: clipID, url: url, from: q.a0, to: q.a1)
                }
            }
            act("square.and.arrow.up", "Share") { shareQuote(q, photo: photo(q)) }
            act("photo.on.rectangle", "Wallpaper") {
                WallpaperTip().invalidate(reason: .actionPerformed)
                wallpaper = q
            }
            .popoverTip(WallpaperTip(), arrowEdge: .bottom)
            act(saved ? "bookmark.fill" : "bookmark", saved ? "Saved" : "Save", on: saved) {
                let s = store.toggleQuote(q)
                router.say(s ? "Quote saved" : "Removed from saved")
            }
            act("book", "Article") {
                clips.stop()
                router.go(.issue(slug: q.slug, article: q.articleID))
            }
        }
        .padding(.horizontal, 16)
        .sheet(item: $wallpaper) { q in
            WallpaperSheet(quote: q, photo: photo(q))
        }
    }

    private func act(_ icon: String, _ label: String, on: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 18, weight: .semibold))
                    .frame(width: 50, height: 50)
                    .background(on ? Color.soiGold : .white.opacity(0.12), in: .circle)
                    .foregroundStyle(on ? Color.soiTealDark : .white)
                    .contentTransition(.symbolEffect(.replace))
                Text(label).font(.jakarta(12, .semibold, relativeTo: .caption)).foregroundStyle(.white.opacity(0.85))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: moving

    private func apply(keepAt: Bool = false) {
        let w = text.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        list = all.filter { q in
            if !cat.isEmpty && !q.topics.contains(cat) { return false }
            if w.isEmpty { return true }
            let h = "\(q.text) \(q.articleTitle)".lowercased()
            return w.allSatisfy { h.contains($0) }
        }
        if !keepAt { at = 0 }
        at = list.isEmpty ? 0 : min(max(0, at), list.count - 1)
        shown = 20
    }

    private func go(_ dir: Int) {
        guard list.count > 1 else { return }
        swiped = true
        clips.stop()
        leaving = dir
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .easeOut(duration: 0.26)) {
            at = (at + dir + list.count) % list.count
            drag = 0
        }
    }

    private func random() {
        guard list.count > 1 else { return }
        var k = at
        while k == at { k = Int.random(in: 0..<list.count) }
        clips.stop()
        spin += 1
        leaving = 0
        withAnimation(.soiSmooth) { at = k }
    }

    private func open(_ q: Quote, proxy: ScrollViewProxy) {
        text = ""
        apply()
        at = max(0, list.firstIndex(of: q) ?? 0)
        withAnimation(.soiSmooth) { proxy.scrollTo("top", anchor: .top) }
    }
}

/// One quote as a photo card.
struct QuoteCard: View {
    let quote: Quote
    let photo: String?

    var body: some View {
        let t = clean(quote.text)
        let size: CGFloat = t.count > 220 ? 15.5 : t.count > 130 ? 18 : 21
        let veil = min(0.72, 0.3 + Double(t.count) / 700)
        let tag = quote.topics.first.map { $0.lowercased().replacingOccurrences(of: "[^a-z]+", with: "", options: .regularExpression) } ?? ""
        ZStack {
            if let photo { Photo(photo, maxPixel: 1000) } else { Color.soiTeal }
            Color.black.opacity(veil)
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: "quote.opening").font(.system(size: 30, weight: .light)).foregroundStyle(Color.soiGold)
                Text(t).font(.cita(size, relativeTo: .title3)).lineSpacing(size * 0.3).foregroundStyle(.white)
                    .minimumScaleFactor(0.7)
                if quote.hadith == "saying" {
                    Text("— Prophet Muhammad ﷺ" + (quote.ref.isEmpty ? "" : " (\(quote.ref))"))
                        .font(.jakarta(12.5, .bold, relativeTo: .footnote)).foregroundStyle(Color.soiGold)
                }
                Text("\(quote.articleTitle) · \(quote.period)").font(.jakarta(11.5, relativeTo: .caption)).foregroundStyle(.white.opacity(0.8))
                if !tag.isEmpty { Text("#\(tag)").font(.jakarta(11.5, relativeTo: .caption)).foregroundStyle(Color.soiGold) }
            }
            .shadow(color: .black.opacity(0.35), radius: 6, y: 1)
            .padding(.horizontal, 26)
            .padding(.vertical, 28)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .clipShape(.rect(cornerRadius: 26))
        .shadow(color: .black.opacity(0.45), radius: 25, y: 20)
    }
}

private struct QuoteRow: View {
    let quote: Quote
    let photo: String?
    let action: () -> Void

    var body: some View {
        var t = clean(quote.text)
        if t.count > 170 { t = String(t.prefix(165)).replacingOccurrences(of: #"\s\S*$"#, with: "", options: .regularExpression) + "…" }
        return Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "quote.opening").font(.system(size: 18, weight: .light)).foregroundStyle(Color.soiGold)
                Text(t).font(.cita(16, relativeTo: .body)).lineSpacing(5).foregroundStyle(.white).multilineTextAlignment(.leading)
                Text(quote.articleTitle).font(.jakarta(11.5, .semibold, relativeTo: .caption)).foregroundStyle(Color.soiGold)
            }
            .shadow(color: .black.opacity(0.35), radius: 4, y: 1)
            .padding(EdgeInsets(top: 16, leading: 18, bottom: 14, trailing: 18))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    if let photo { Photo(photo, maxPixel: 700) } else { Color.soiTeal }
                    Color.black.opacity(min(0.75, 0.35 + Double(t.count) / 600))
                }
            }
            .clipShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.press)
        .accessibilityLabel(t)
    }
}

/// Shares a quote as a picture (the card) with its words, through the system share sheet.
@MainActor
func shareQuote(_ q: Quote, photo: String?) {
    var items: [Any] = [q.shareText.replacingOccurrences(of: "spiritofislam.co.in", with: "https://spiritofislam.co.in/quotes/")]
    let card = QuoteCard(quote: q, photo: photo).frame(width: 360, height: 480).environment(\.colorScheme, .dark)
    let r = ImageRenderer(content: card)
    r.scale = 3
    if let img = r.uiImage { items.insert(img, at: 0) }
    presentShare(items)
}

@MainActor
func presentShare(_ items: [Any]) {
    let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
    guard let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
          let root = scene.keyWindow?.rootViewController else { return }
    var top = root
    while let p = top.presentedViewController { top = p }
    vc.popoverPresentationController?.sourceView = top.view
    vc.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
    top.present(vc, animated: true)
}
