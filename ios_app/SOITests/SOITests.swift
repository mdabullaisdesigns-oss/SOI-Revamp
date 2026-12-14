import Testing
import Foundation
@testable import SOI

/// Checks that the app picks the same photos and quotes as the website, and that its bundled content loads.
struct SOITests {
    @Test func hashMatchesTheWebsite() {
        // values from the website's `h = (h * 31 + c) | 0`
        #expect(jsHash("issue2026-11") == 1_241_280_167)
        #expect(jsHash("hello") == 299_566_379)
        #expect(jsHash("art1a0", seed: 0) == 1_409_152_355)
        #expect(jsHash("Spirit of Islam — peace ﷺ") == 1_778_824_489)
    }

    @Test func photoPickerGivesEachPlaceItsOwnPhoto() {
        let p = PhotoPicker()
        let a = p.take("issue2026-11"), b = p.take("art1a0")
        #expect(a != b)
        #expect(p.take("issue2026-11") == a)
        #expect(!soiTopics.map(\.photo).contains(a))
    }

    @Test func shortPeriods() {
        #expect(shortPeriod("November–December 2026") == "Nov–Dec 2026")
        #expect(mmss(65) == "1:05")
        #expect(mmss(3725) == "1:02:05")
    }

    @Test @MainActor func bundledContentLoads() async {
        let c = ContentStore()
        await c.load()
        #expect(c.issues.count > 100)
        #expect(c.latest != nil)
        #expect(!c.quotes.isEmpty)
        #expect(!c.articles.isEmpty)
        #expect(quoteOfDay(c.quotes, now: Date()) != nil)
        if let l = c.latest { #expect(ImageLoader.exists(l.cover)) }
    }

    @Test @MainActor func readingSampleShowsUntilFiveArticles() async {
        let c = ContentStore()
        await c.load()
        let d = ReadingData.make(content: c, read: [:])
        #expect(d?.demo == true)
        #expect((d?.suggestions.count ?? 0) > 0)
    }
}
