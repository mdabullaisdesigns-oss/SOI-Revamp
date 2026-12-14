import CoreSpotlight
import UniformTypeIdentifiers

/// Puts every issue and article in the iPhone's own search, so typing "patience" on the Home Screen finds
/// the articles about it. Runs once per content version, in the background.
enum Spotlight {
    static let issueDomain = "in.co.spiritofislam.app.issue"
    static let articleDomain = "in.co.spiritofislam.app.article"

    /// "issue/<slug>" or "article/<slug>/<id>"
    static func route(for identifier: String) -> Route? {
        let p = identifier.split(separator: "/", maxSplits: 2).map(String.init)
        switch p.first {
        case "issue" where p.count == 2: return .issue(slug: p[1])
        case "article" where p.count == 3: return .issue(slug: p[1], article: p[2])
        default: return nil
        }
    }

    @MainActor static func index(_ content: ContentStore) {
        guard CSSearchableIndex.isIndexingAvailable(), !UITest.on else { return }
        // a new issue, or a new build of the app, indexes again
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        let version = "\(content.issues.count)-\(content.issues.last?.slug ?? "")-\(build)"
        let key = "soiSpotlightVersion"
        guard UserDefaults.standard.string(forKey: key) != version else { return }
        let issues = content.issues
        Task.detached(priority: .background) {
            var items: [CSSearchableItem] = []
            for i in issues {
                let a = CSSearchableItemAttributeSet(contentType: .content)
                a.title = "Spirit of Islam · \(i.label)"
                a.contentDescription = i.line.isEmpty ? i.arts.prefix(4).map(\.title).joined(separator: " · ") : i.line
                a.keywords = ["Spirit of Islam", "SOI", "magazine", i.period]
                a.thumbnailURL = Bundled.url(i.cover)
                items.append(CSSearchableItem(uniqueIdentifier: "issue/\(i.slug)", domainIdentifier: issueDomain, attributeSet: a))
                for r in i.arts {
                    let b = CSSearchableItemAttributeSet(contentType: .text)
                    b.title = r.title
                    b.contentDescription = [r.kicker, i.label, r.minutes > 0 ? "\(r.minutes) min" : ""].filter { !$0.isEmpty }.joined(separator: " · ")
                    b.keywords = ["Spirit of Islam", r.kicker].filter { !$0.isEmpty }
                    b.thumbnailURL = Bundled.url(i.cover)
                    items.append(CSSearchableItem(uniqueIdentifier: "article/\(i.slug)/\(r.id)", domainIdentifier: articleDomain, attributeSet: b))
                }
            }
            do {
                try await CSSearchableIndex.default().deleteSearchableItems(withDomainIdentifiers: [issueDomain, articleDomain])
                try await CSSearchableIndex.default().indexSearchableItems(items)
                await MainActor.run { UserDefaults.standard.set(version, forKey: key) }
            } catch {
                // the index tries again on the next launch
            }
        }
    }
}
