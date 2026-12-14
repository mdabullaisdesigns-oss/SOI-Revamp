import SwiftUI

/// The article text, drawn from the issue data with the website's styles (site/assets/css/issue.css):
/// the first letter, quotes, thoughts, verses, notes, people, lists and links. The sentence being read
/// aloud is marked in gold, and tapping a sentence moves the voice there.
struct Reader: View {
    let article: Article
    /// the sentence the voice is reading, when this article is the one playing and read-along is on
    var lit: Int = -1
    /// whether a tap on a sentence moves the voice there
    var tappable = false
    var onSentence: (Int) -> Void = { _ in }
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(article.blocks.enumerated()), id: \.offset) { i, b in
                BlockView(block: b, ctx: ReaderContext(lit: b.sentences.map { $0.contains(lit) } == true ? lit : -1, tappable: tappable), first: i == 0)
                    .id(Reader.anchor(article.id, i))
            }
        }
        .environment(\.openURL, OpenURLAction { url in
            if url.scheme == "soi-sentence", let s = Int(url.host() ?? "") {
                onSentence(s)
                return .handled
            }
            return .systemAction(url)
        })
    }

    static func anchor(_ article: String, _ block: Int) -> String { "\(article)#\(block)" }

    /// the top-level block that holds sentence `s`
    static func block(of s: Int, in a: Article) -> Int? {
        a.blocks.firstIndex { $0.sentences?.contains(s) == true }
    }
}

struct ReaderContext: Hashable {
    var lit: Int
    var tappable: Bool
}

/// How a line of text looks.
struct ReaderStyle: Hashable {
    var size: CGFloat = 16.5
    var cita = false
    var bold = false
    var italic = false
    var color: Color = .soiText
    var spacing: CGFloat = 0.85
    var align: TextAlignment = .leading
    var role: Font.TextStyle = .body

    static let body = ReaderStyle()

    func font(bold b: Bool? = nil, italic i: Bool? = nil, size s: CGFloat? = nil) -> Font {
        let bb = b ?? bold, ii = i ?? italic, ss = s ?? size
        return cita ? .cita(ss, bold: bb, italic: ii, relativeTo: role) : .jakarta(ss, bb ? .bold : .regular, italic: ii, relativeTo: role)
    }
}

extension EnvironmentValues {
    /// Article text size, on top of the phone's own text size: 0.9, 1, 1.15 or 1.3
    @Entry var readerScale: CGFloat = 1
}

private let litInk = Color(hex: 0x12323E)

/// One block: a paragraph, or a box (quote, thought, verse, note…) with blocks inside.
struct BlockView: View {
    let block: Block
    let ctx: ReaderContext
    var first = false
    /// restyles plain paragraphs inside a box (a quote's lines are italic Cita, and so on)
    var tone: ReaderStyle?

    var body: some View {
        let b = block
        switch b.kind {
        case "first":
            SentenceText(runs: b.runs, style: .body, ctx: ctx, dropCap: true).gap()
        case "lead":
            SentenceText(runs: b.runs, style: ReaderStyle(size: 18, color: .soiAccent, spacing: 0.7), ctx: ctx).gap()
        case "fn":
            SentenceText(runs: b.runs, style: ReaderStyle(size: 13, color: .soiMuted, spacing: 0.6, role: .footnote), ctx: ctx).gap(bottom: 12)
        case "byline":
            SentenceText(runs: b.runs, style: ReaderStyle(size: 17.6, cita: true, italic: true, color: .soiAccent, spacing: 0.4, align: .trailing), ctx: ctx).gap(top: 4)
        case "bismillah":
            SentenceText(runs: b.runs, style: ReaderStyle(size: 18.4, cita: true, italic: true, color: .soiAccent, spacing: 0.5, align: .center), ctx: ctx).gap()
        case "contact":
            SentenceText(runs: b.runs, style: ReaderStyle(size: 13.6, color: .soiMuted, spacing: 0.6, align: .trailing, role: .footnote), ctx: ctx).gap()
        case "h":
            SentenceText(runs: b.runs, style: ReaderStyle(size: 21, cita: true, bold: true, color: .soiAccent, spacing: 0.3, role: .title3), ctx: ctx)
                .accessibilityAddTraits(.isHeader)
                .gap(top: first ? 0 : 13, bottom: 11)
        case "qh":
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Diamond(size: 8).offset(y: -3)
                SentenceText(runs: b.runs, style: ReaderStyle(size: 21, cita: true, bold: true, color: .soiAccent, spacing: 0.3, role: .title3), ctx: ctx)
            }
            .accessibilityAddTraits(.isHeader)
            .gap(top: first ? 0 : 13, bottom: 11)
        case "h4":
            SentenceText(runs: b.runs, style: ReaderStyle(size: 18, cita: true, bold: true, color: .soiInk, spacing: 0.3, role: .headline), ctx: ctx)
                .accessibilityAddTraits(.isHeader)
                .gap(bottom: 10)
        case "links":
            LinkPills(runs: b.runs).gap(bottom: 14)
        case "end":
            EndMark()
        case "img":
            ArticleImage(path: Bundled.path(forWeb: b.img), alt: b.alt).gap()
        case "li":
            SentenceText(runs: b.runs, style: ReaderStyle(spacing: 0.75), ctx: ctx).gap(bottom: 8)
        case "quote":
            Kids(block: b, ctx: ctx, tone: ReaderStyle(size: 22, cita: true, italic: true, color: .soiAccent, spacing: 0.4, role: .title3), gap: 10)
                .padding(.leading, 22)
                .overlay(alignment: .leading) { Rectangle().fill(Color.soiGold).frame(width: 3) }
                .gap(top: 6, bottom: 26)
        case "thought":
            VStack(spacing: 0) {
                ThoughtRule()
                Kids(block: b, ctx: ctx, tone: ReaderStyle(size: 24, cita: true, color: .soiAccent, spacing: 0.32, align: .center, role: .title2), gap: 10)
                    .padding(.horizontal, 8).padding(.vertical, 26)
                ThoughtRule()
            }
            .gap(top: 8, bottom: 30)
        case "ayah":
            Kids(block: b, ctx: ctx, tone: ReaderStyle(size: 19.5, cita: true, color: .soiAccent, spacing: 0.6, role: .title3), gap: 8)
                .padding(EdgeInsets(top: 18, leading: 21, bottom: 18, trailing: 18))
                .background(Color.soiAccent.opacity(0.06))
                .overlay(alignment: .leading) { Rectangle().fill(Color.soiGold).frame(width: 3) }
                .gap(top: 4, bottom: 26)
        case "note":
            VStack(alignment: .leading, spacing: 8) {
                if !b.label.isEmpty {
                    Text(b.label).kicker(10.5, color: .soiAccent, spacing: 0.16)
                }
                Kids(block: b, ctx: ctx, tone: ReaderStyle(size: 15, spacing: 0.75), gap: 12)
            }
            .padding(EdgeInsets(top: 20, leading: 22, bottom: 14, trailing: 22))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.soiGold.opacity(0.22), in: .rect(cornerRadius: 14))
            .gap(top: 4, bottom: 26)
        case "intro":
            Kids(block: b, ctx: ctx, tone: nil)
                .padding(EdgeInsets(top: 16, leading: 20, bottom: 4, trailing: 18))
                .background(Color.soiGold.opacity(0.16), in: UnevenRoundedRectangle(bottomTrailingRadius: 14, topTrailingRadius: 14))
                .overlay(alignment: .leading) { Rectangle().fill(Color.soiGold).frame(width: 3) }
                .gap(bottom: 24)
        case "news":
            Kids(block: b, ctx: ctx, tone: nil)
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) { Rectangle().fill(Color.soiLine).frame(height: 1) }
                .gap(bottom: 22)
        case "book", "box":
            Kids(block: b, ctx: ctx, tone: nil)
                .padding(EdgeInsets(top: 16, leading: 18, bottom: 4, trailing: 18))
                .background(b.kind == "book" ? Color.soiBackground : Color.clear, in: .rect(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.soiLine))
                .gap(bottom: b.kind == "book" ? 12 : 19)
        case "list":
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(b.kids.enumerated()), id: \.offset) { i, item in
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text(b.ordered ? "\(i + 1)." : "•")
                            .font(.jakarta(16, .heavy))
                            .foregroundStyle(Color.soiAccent)
                            .frame(width: 26, alignment: .leading)
                        SentenceText(runs: item.runs, style: ReaderStyle(spacing: 0.75), ctx: ctx)
                    }
                }
            }
            .gap(bottom: 12)
        case "person":
            PersonQuote(block: b, ctx: ctx).gap(top: 6, bottom: 26)
        case "sign", "books":
            Kids(block: b, ctx: ctx, tone: nil)
        default: // p, firstq and anything new
            if b.isBox {
                Kids(block: b, ctx: ctx, tone: tone)
            } else {
                SentenceText(runs: b.runs, style: tone ?? .body, ctx: ctx).gap(bottom: tone != nil ? 10 : 19)
            }
        }
    }
}

/// the blocks inside a box
private struct Kids: View {
    let block: Block
    let ctx: ReaderContext
    let tone: ReaderStyle?
    var gap: CGFloat = 19

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(block.kids.enumerated()), id: \.offset) { i, k in
                if let tone, k.kind == "p" || k.kind == "firstq" {
                    SentenceText(runs: k.runs, style: tone, ctx: ctx)
                        .padding(.bottom, i == block.kids.count - 1 ? 0 : gap)
                } else {
                    BlockView(block: k, ctx: ctx, first: i == 0, tone: tone)
                }
            }
        }
    }
}

extension View {
    fileprivate func gap(top: CGFloat = 0, bottom: CGFloat = 19) -> some View {
        padding(.top, top).padding(.bottom, bottom)
    }
}

// MARK: - text with sentences

/// One paragraph whose sentences can be marked while they are read, and tapped.
struct SentenceText: View {
    let runs: [Run]
    let style: ReaderStyle
    let ctx: ReaderContext
    var dropCap = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.readerScale) private var scale

    /// the style with the reader's chosen text size (Profile › Article text size)
    private var sized: ReaderStyle {
        var x = style
        x.size *= scale
        return x
    }

    var body: some View {
        let (text, sentences) = built
        Text(text)
            .lineSpacing(sized.size * sized.spacing * 0.62)
            .multilineTextAlignment(sized.align)
            .tint(sized.color)
            .frame(maxWidth: .infinity, alignment: sized.align == .center ? .center : sized.align == .trailing ? .trailing : .leading)
            .fixedSize(horizontal: false, vertical: true)
            // VoiceOver: turn the rotor to Sentences to move one sentence at a time
            .accessibilityRotor("Sentences", textRanges: sentences)
    }

    /// the paragraph, and where each of its sentences sits in the plain text (for the VoiceOver rotor)
    private var built: (AttributedString, [Range<String.Index>]) {
        var out = AttributedString()
        var capDone = !dropCap
        var spans: [(s: Int, from: Int, to: Int)] = []
        var count = 0
        for r in runs {
            let start = count
            var text = r.text
            if !capDone, let first = text.firstIndex(where: { !$0.isWhitespace }), text[first].isLetter {
                // the first letter, large, in teal Cita, as the website's drop cap
                var cap = AttributedString(String(text[first]))
                cap.font = .cita(sized.size * 2.9, bold: true, relativeTo: .largeTitle)
                cap.foregroundColor = .soiAccent
                cap.baselineOffset = -2
                out += cap
                text = String(text[text.index(after: first)...])
                capDone = true
            }
            var a = AttributedString(text)
            a.font = r.ref ? sized.font(bold: true, size: sized.size * 0.82) : sized.font(bold: r.bold || sized.bold, italic: r.italic || sized.italic)
            a.foregroundColor = r.ref ? .soiAccent : sized.color
            if r.link, !r.href.isEmpty, let u = URL(string: SOIConfig.abs(r.href)) {
                a.link = u
                a.underlineStyle = Text.LineStyle(pattern: .solid, color: .soiGold)
            } else if r.s >= 0 && ctx.tappable, let u = URL(string: "soi-sentence://\(r.s)") {
                a.link = u
            }
            if r.s >= 0 && r.s == ctx.lit {
                a.backgroundColor = Color.soiGold.opacity(scheme == .dark ? 0.35 : 0.5)
                if scheme != .dark { a.foregroundColor = litInk }
            }
            out += a
            count = out.characters.count
            if r.s >= 0 {
                if let last = spans.last, last.s == r.s { spans[spans.count - 1].to = count } else { spans.append((r.s, start, count)) }
            }
        }
        let plain = String(out.characters)
        let ranges: [Range<String.Index>] = spans.compactMap { sp in
            guard sp.to > sp.from, sp.to <= plain.count else { return nil }
            let a = plain.index(plain.startIndex, offsetBy: sp.from)
            let b = plain.index(plain.startIndex, offsetBy: sp.to)
            return a..<b
        }
        return (out, ranges)
    }
}

// MARK: - boxes

struct Diamond: View {
    var size: CGFloat = 8
    var color: Color = .soiGold

    var body: some View {
        Rectangle().fill(color).frame(width: size, height: size).rotationEffect(.degrees(45)).accessibilityHidden(true)
    }
}

/// gold rules above and below a thought, with a small diamond in the middle of each
private struct ThoughtRule: View {
    var body: some View {
        ZStack {
            Rectangle().fill(Color.soiGold).frame(height: 1)
            Diamond(size: 8).padding(.horizontal, 7).background(Color.soiCard)
        }
        .frame(height: 12)
    }
}

/// three small gold diamonds where an article ends
private struct EndMark: View {
    var body: some View {
        HStack(spacing: 8) { ForEach(0..<3, id: \.self) { _ in Diamond(size: 6) } }
            .frame(maxWidth: .infinity)
            .padding(.top, 10).padding(.bottom, 8)
    }
}

/// a person's words: round photo with a gold ring, the quote and who said it
private struct PersonQuote: View {
    let block: Block
    let ctx: ReaderContext

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !block.img.isEmpty {
                Photo(Bundled.path(forWeb: block.img), maxPixel: 200)
                    .frame(width: 60, height: 60)
                    .clipShape(.circle)
                    .padding(2)
                    .background(Color.soiCard, in: .circle)
                    .overlay(Circle().strokeBorder(Color.soiGold, lineWidth: 2))
                    .accessibilityLabel(block.alt)
            }
            SentenceText(runs: block.runs, style: ReaderStyle(size: 20, cita: true, italic: true, color: .soiAccent, spacing: 0.45, role: .title3), ctx: ctx)
            if !block.by.isEmpty {
                Text(block.by).font(.jakarta(11.5, .bold, relativeTo: .caption)).tracking(1.15).textCase(.uppercase).foregroundStyle(Color.soiMuted)
            }
        }
        .padding(.top, 22)
        .overlay(alignment: .top) { Rectangle().fill(Color.soiAccent.opacity(0.15)).frame(height: 1) }
    }
}

/// link pills ("Download PDF", "Read on Kindle", an email address)
private struct LinkPills: View {
    let runs: [Run]
    @Environment(\.openURL) private var openURL

    var body: some View {
        FlowRow(spacing: 8) {
            ForEach(Array(runs.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }.enumerated()), id: \.offset) { _, r in
                Button {
                    if let u = URL(string: SOIConfig.abs(r.href)) { openURL(u) }
                } label: {
                    Text(r.text.trimmingCharacters(in: .whitespaces))
                        .font(.jakarta(12.5, .bold, relativeTo: .footnote))
                        .foregroundStyle(Color.soiAccent)
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .overlay(Capsule().strokeBorder(Color.soiAccent, lineWidth: 1.5))
                }
                .buttonStyle(.press)
                .disabled(r.href.isEmpty)
            }
        }
    }
}

/// a picture in an article, at its own shape
private struct ArticleImage: View {
    let path: String
    let alt: String
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFit()
                    .clipShape(.rect(cornerRadius: 14))
                    .accessibilityLabel(alt)
            } else {
                Color.clear.frame(height: 0)
            }
        }
        .task(id: path) { image = await ImageLoader.load(path, maxPixel: 1400) }
    }
}

/// Lays out its pieces in rows, moving to the next row when one is full.
struct FlowRow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > width { y += row + spacing; x = 0; row = 0 }
            x += s.width + spacing
            row = max(row, s.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX && x + s.width > bounds.maxX { y += row + spacing; x = bounds.minX; row = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            row = max(row, s.height)
        }
    }
}
