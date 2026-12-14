import Foundation
import SwiftData

/// An article someone kept with the Save button under its title. Kept with SwiftData, so the list stays
/// in order and survives updates of the app.
@Model
final class SavedArticle {
    #Unique<SavedArticle>([\.slug, \.article])

    var slug: String
    var article: String
    var title: String
    /// "Issue 133 · Nov–Dec 2026"
    var label: String
    var minutes: Int
    var audio: Bool
    var at: Date

    init(_ issue: IssueData, _ a: Article) {
        slug = issue.slug
        article = a.id
        title = a.title
        label = (issue.number.map { "Issue \($0) · " } ?? "") + shortPeriod(issue.period)
        minutes = a.minutes
        audio = a.hasAudio
        at = .now
    }
}
