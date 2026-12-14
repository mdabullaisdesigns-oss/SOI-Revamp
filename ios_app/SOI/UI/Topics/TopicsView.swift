import SwiftUI

func topicCounts(_ all: [ArticleIndex]) -> [String: Int] {
    var c: [String: Int] = [:]
    for a in all { for t in a.topics { c[t, default: 0] += 1 } }
    return c
}

/// Topics: a photo card for each topic.
struct TopicsView: View {
    @Environment(ContentStore.self) private var content
    @Environment(Router.self) private var router

    var body: some View {
        let counts = topicCounts(content.articles)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Every article of every issue, gathered by what it is about.")
                    .font(.jakarta(14, relativeTo: .body)).foregroundStyle(Color.soiMuted)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
                    ForEach(soiTopics, id: \.name) { t in
                        let n = counts[t.name] ?? 0
                        Button { router.go(.topics(t.name)) } label: {
                            ZStack(alignment: .bottomLeading) {
                                Photo(natureAsset(t.photo, small: true), maxPixel: 520)
                                Veil()
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(t.name).font(.cita(19, relativeTo: .headline)).foregroundStyle(.white).multilineTextAlignment(.leading)
                                    Text("\(n) articles").font(.jakarta(12, .semibold, relativeTo: .caption)).foregroundStyle(.white.opacity(0.85))
                                }
                                .padding(14)
                            }
                            .frame(height: 200)
                            .clipShape(.rect(cornerRadius: 22))
                        }
                        .buttonStyle(.press)
                        .accessibilityLabel("\(t.name), \(n) articles")
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(Color.soiBackground)
        .navigationTitle("Topics")
    }
}

/// One topic: its photo, then its articles newest first, 30 at a time.
struct TopicView: View {
    let topic: String
    @Environment(ContentStore.self) private var content
    @Environment(Store.self) private var store
    @State private var shown = 30
    @State private var solid = false

    var body: some View {
        let photo = soiTopics.first { $0.name == topic }?.photo ?? "n04"
        let list = Array(content.articles.filter { $0.topics.contains(topic) }.reversed())
        GeometryReader { g in
            let heroH = min(max(g.size.height * 0.46, 300), 520)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Photo(natureAsset(photo), maxPixel: 1200)
                        .frame(height: heroH)
                        .frame(maxWidth: .infinity)
                        .clipped()
                        .visualEffect { c, p in
                            let y = p.frame(in: .scrollView(axis: .vertical)).minY
                            return c.offset(y: y > 0 ? -y : -y * 0.4)
                        }
                        .overlay(alignment: .bottom) {
                            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                                .fill(Color.soiBackground).frame(height: 28)
                        }
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TOPIC").kicker(11, color: .soiOlive, spacing: 0.14)
                        Text(topic).font(.cita(32, relativeTo: .largeTitle)).foregroundStyle(Color.soiInk).accessibilityAddTraits(.isHeader)
                        Text("\(list.count) articles, newest first").font(.jakarta(13, relativeTo: .footnote)).foregroundStyle(Color.soiMuted)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
                    LazyVStack(spacing: 8) {
                        ForEach(list.prefix(shown)) { a in
                            ArticleRow(article: a, period: content.issueIndex[a.slug]?.period ?? "", read: store.isRead(a.slug, a.articleID))
                        }
                        if list.count > shown {
                            Button { shown += 30 } label: {
                                Text("Show more").font(.jakarta(14, .bold, relativeTo: .body)).foregroundStyle(.white)
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .background(Color.soiTeal, in: .rect(cornerRadius: 14))
                            }
                            .buttonStyle(.press)
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
                .padding(.bottom, 30)
            }
            .ignoresSafeArea(edges: .top)
            .onScrollGeometryChange(for: Bool.self) { s in s.contentOffset.y + s.contentInsets.top > heroH - 120 } action: { _, on in
                withAnimation(.easeOut(duration: 0.2)) { solid = on }
            }
        }
        .background(Color.soiBackground)
        .navigationTitle(solid ? topic : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(solid ? .automatic : .hidden, for: .navigationBar)
    }
}

/// An article in a list: its issue's cover, title, "issue · N min", and a tick once read. Opens the article.
struct ArticleRow<Trailing: View>: View {
    let article: ArticleIndex
    let period: String
    let read: Bool
    @ViewBuilder var trailing: Trailing
    @Environment(Router.self) private var router

    var body: some View {
        HStack(spacing: 12) {
            Button { router.go(.issue(slug: article.slug, article: article.articleID)) } label: {
                HStack(spacing: 12) {
                    Cover(slug: article.slug, width: 40, radius: 4, shadow: false)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(article.title).font(.cita(16, relativeTo: .headline)).foregroundStyle(Color.soiInk).multilineTextAlignment(.leading)
                        Text(([period].filter { !$0.isEmpty } + (article.minutes > 0 ? ["\(article.minutes) min"] : [])).joined(separator: " · "))
                            .font(.jakarta(11.5, .medium, relativeTo: .caption)).foregroundStyle(Color.soiMuted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if read {
                        Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.soiGreen)
                            .accessibilityLabel("Read")
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.press(0.985))
            trailing
        }
        .padding(10)
        .background(Color.soiCard, in: .rect(cornerRadius: 16))
    }
}

extension ArticleRow where Trailing == EmptyView {
    init(article: ArticleIndex, period: String, read: Bool) {
        self.init(article: article, period: period, read: read) { EmptyView() }
    }
}
