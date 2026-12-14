import XCTest
import UIKit

/// Draws the main screens and saves pictures of them. The folder comes from TEST_RUNNER_SHOTS
/// (xcodebuild passes it on as SHOTS); the pictures are also attached to the test results.
final class ScreenshotTests: XCTestCase {
    private var dir: URL?

    override func setUp() {
        continueAfterFailure = true
        if let d = ProcessInfo.processInfo.environment["SHOTS"], !d.isEmpty {
            dir = URL(fileURLWithPath: d)
            try? FileManager.default.createDirectory(at: dir!, withIntermediateDirectories: true)
        }
    }

    private func launch(_ time: String, dark: Bool = false, seed: Bool = true, extra: [String] = [], waitFor: ((XCUIApplication) -> XCUIElement)? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-SOI_UITEST", "YES", "-SOI_NOW", time, "-SOI_SEED", seed ? "YES" : "NO", "-SOI_DARK", dark ? "YES" : "NO"] + extra
        app.launch()
        let mark = waitFor?(app) ?? app.staticTexts["Assalamu alaikum"]
        XCTAssertTrue(mark.waitForExistence(timeout: 25))
        sleep(2) // let the photos fade in
        return app
    }

    private func shot(_ name: String) {
        let s = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: s)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        if let dir { try? s.pngRepresentation.write(to: dir.appendingPathComponent("\(name).png")) }
    }

    private var idiom: String { UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone" }

    @MainActor func testHomeMorning() {
        let app = launch("2026-12-12T08:30:00")
        shot("\(idiom)-01-home-morning")
        let scroll = app.scrollViews.firstMatch
        for i in 2...7 {
            scroll.swipeUp(velocity: .slow)
            sleep(1)
            shot("\(idiom)-0\(i)-home-scroll")
        }
    }

    @MainActor func testMenu() {
        let app = launch("2026-12-12T13:30:00")
        app.buttons["Menu"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Close menu"].firstMatch.waitForExistence(timeout: 5))
        sleep(1)
        shot("\(idiom)-08-menu")
    }

    @MainActor func testHomeEveningAndNight() {
        _ = launch("2026-12-12T18:40:00", seed: false)
        shot("\(idiom)-09-home-evening")
        let app = launch("2026-12-12T22:30:00", dark: true)
        shot("\(idiom)-10-home-night-dark")
        app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-11-home-night-dark-scroll")
    }

    @MainActor func testLargeText() {
        _ = launch("2026-12-12T08:30:00", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        shot("\(idiom)-12-home-large-text")
    }

    // MARK: phase 2: the issue, the reader and the player

    private func issueTabs(_ app: XCUIApplication) -> XCUIElement { app.buttons["Read & Listen"].firstMatch }

    @MainActor func testIssuePage() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "issue"], waitFor: issueTabs)
        shot("\(idiom)-p2-01-issue")
        app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p2-02-issue-articles")
        let audio = app.buttons["Audio only"].firstMatch
        if audio.exists {
            audio.tap()
            sleep(1)
            shot("\(idiom)-p2-03-issue-audio-only")
        }
    }

    @MainActor func testArticleReadAlong() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_PLAYING", "YES", "-SOI_OPEN", "article"], waitFor: issueTabs)
        sleep(1)
        shot("\(idiom)-p2-04-article-read-along")
        app.scrollViews.firstMatch.swipeDown(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p2-05-article-listen-card")
    }

    @MainActor func testPlayer() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_PLAYING", "YES", "-SOI_OPEN", "player"], waitFor: { $0.buttons["Close the player"].firstMatch })
        sleep(1)
        shot("\(idiom)-p2-06-player")
        let words = app.buttons["See the words as they are spoken"].firstMatch
        if words.exists {
            words.tap()
            sleep(1)
            shot("\(idiom)-p2-07-player-words")
        }
    }

    @MainActor func testListeningBarAndDark() {
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_PLAYING", "YES"])
        shot("\(idiom)-p2-08-home-listening-bar")
        _ = launch("2026-12-12T22:30:00", dark: true, extra: ["-SOI_PLAYING", "YES", "-SOI_OPEN", "article"], waitFor: issueTabs)
        sleep(1)
        shot("\(idiom)-p2-09-article-dark")
        _ = launch("2026-12-12T22:30:00", dark: true, extra: ["-SOI_PLAYING", "YES", "-SOI_OPEN", "player"], waitFor: { $0.buttons["Close the player"].firstMatch })
        sleep(1)
        shot("\(idiom)-p2-10-player-dark")
    }

    // MARK: phase 3: archive, search, quotes, topics, saved and downloads

    private func bar(_ title: String) -> (XCUIApplication) -> XCUIElement { { $0.navigationBars[title].firstMatch } }

    @MainActor func testArchive() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "archive"],
                         waitFor: { $0.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Every issue")).firstMatch })
        shot("\(idiom)-p3-01-archive")
        app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p3-02-archive-years")
    }

    @MainActor func testSearch() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "search"], waitFor: bar("Search"))
        shot("\(idiom)-p3-03-search")
        let field = app.searchFields.firstMatch
        if field.waitForExistence(timeout: 5) {
            field.tap()
            field.typeText("patience")
            sleep(2)
            shot("\(idiom)-p3-04-search-results")
        }
    }

    @MainActor func testQuotes() {
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "quotes"], waitFor: bar("Quotes"))
        sleep(1)
        shot("\(idiom)-p3-05-quotes")
    }

    @MainActor func testTopics() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "topics"], waitFor: bar("Topics"))
        shot("\(idiom)-p3-06-topics")
        _ = app
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "topic"], waitFor: { $0.buttons["Back"].firstMatch })
        sleep(1)
        shot("\(idiom)-p3-07-topic")
    }

    @MainActor func testSavedAndDownloads() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "saved"], waitFor: bar("Saved"))
        shot("\(idiom)-p3-08-saved-issues")
        app.buttons["Articles"].firstMatch.tap()
        sleep(1)
        shot("\(idiom)-p3-09-saved-articles")
        app.buttons["Quotes"].firstMatch.tap()
        sleep(1)
        shot("\(idiom)-p3-10-saved-quotes")
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "downloads"], waitFor: bar("Downloads"))
        shot("\(idiom)-p3-11-downloads")
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "audio"], waitFor: issueTabs)
        sleep(1)
        shot("\(idiom)-p3-12-issue-download-all")
    }

    @MainActor func testSavedDark() {
        _ = launch("2026-12-12T22:30:00", dark: true, extra: ["-SOI_OPEN", "saved"], waitFor: bar("Saved"))
        shot("\(idiom)-p3-13-saved-dark")
    }

    // MARK: phase 4

    @MainActor func testQuiz() {
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "quiz"], waitFor: { $0.buttons["Begin the quiz"].firstMatch })
        shot("\(idiom)-p4-01-quiz-intro")
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "quiz", "-SOI_QUIZ", "answered"], waitFor: { $0.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Read it in the article")).firstMatch })
        shot("\(idiom)-p4-02-quiz-answered")
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "quiz", "-SOI_QUIZ", "result"], waitFor: { $0.buttons["Try again"].firstMatch })
        shot("\(idiom)-p4-03-quiz-result")
    }

    @MainActor func testProfile() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "profile", "-SOI_ACCOUNT", "YES"], waitFor: { $0.staticTexts["My reading"].firstMatch })
        shot("\(idiom)-p4-04-profile")
        app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p4-05-profile-scroll")
        app.buttons["Article text size"].firstMatch.tap()
        sleep(2)
        shot("\(idiom)-p4-06-text-size")
        _ = launch("2026-12-12T09:00:00", seed: false, extra: ["-SOI_OPEN", "profile"], waitFor: { $0.buttons["Sign in"].firstMatch })
        shot("\(idiom)-p4-07-profile-signed-out")
        let signApp = launch("2026-12-12T09:00:00", seed: false, extra: ["-SOI_OPEN", "signin"], waitFor: { $0.staticTexts["Keep your reading safe"].firstMatch })
        shot("\(idiom)-p4-08-sign-in")
        signApp.buttons["Continue with email"].firstMatch.tap()
        XCTAssertTrue(signApp.staticTexts["Sign in with email"].firstMatch.waitForExistence(timeout: 10))
        sleep(1)
        shot("\(idiom)-p4-16-email-sign-in")
        signApp.buttons["New here? Create an account"].firstMatch.tap()
        XCTAssertTrue(signApp.staticTexts["Create your account"].firstMatch.waitForExistence(timeout: 10))
        sleep(1)
        shot("\(idiom)-p4-17-email-create")
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "gems", "-SOI_ACCOUNT", "YES"], waitFor: { $0.staticTexts["SOI Gems"].firstMatch })
        shot("\(idiom)-p4-09-gems")
    }

    @MainActor func testWelcomeTour() {
        for k in 0...5 {
            _ = launch("2026-12-12T09:00:00", seed: false, extra: ["-SOI_OPEN", "welcome", "-SOI_WELCOME", "\(k)"],
                       waitFor: { k < 5 ? $0.buttons["Next"].firstMatch : $0.buttons["Not now – just read"].firstMatch })
            shot("\(idiom)-p4-1\(k)-welcome-\(k + 1)")
        }
    }

    @MainActor func testAboutContactVideo() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "about"], waitFor: { $0.staticTexts["Spirit of Islam Magazine"].firstMatch })
        shot("\(idiom)-p4-20-about")
        app.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p4-21-about-topics")
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "founder"], waitFor: { $0.staticTexts["Maulana Wahiduddin Khan"].firstMatch })
        sleep(1)
        shot("\(idiom)-p4-22-about-founder")
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "contact"], waitFor: { $0.staticTexts["How may we help you?"].firstMatch })
        shot("\(idiom)-p4-23-contact")
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "designer"], waitFor: { $0.staticTexts["Made with care"].firstMatch })
        shot("\(idiom)-p4-24-designer")
        _ = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "video"], waitFor: { $0.buttons["Close video"].firstMatch })
        shot("\(idiom)-p4-25-video")
    }

    // MARK: phase 5

    @MainActor func testWidgetsPage() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_PLAYING", "YES", "-SOI_ACCOUNT", "YES", "-SOI_OPEN", "widgets"],
                         waitFor: { $0.staticTexts["On your Home Screen, Lock Screen and with Siri"].firstMatch })
        sleep(2)
        shot("\(idiom)-p5-01-widgets")
        app.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p5-02-widgets-medium")
        app.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p5-03-widgets-large")
        app.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p5-04-lock-screen")
        app.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p5-05-siri")
        app.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-p5-06-wallpaper-alerts")
    }

    @MainActor func testWallpaper() {
        let app = launch("2026-12-12T09:00:00", extra: ["-SOI_OPEN", "quotes"], waitFor: { $0.buttons["Wallpaper"].firstMatch })
        shot("\(idiom)-p5-07-quotes-wallpaper-button")
        app.buttons["Wallpaper"].firstMatch.tap()
        _ = app.buttons["Save to Photos"].firstMatch.waitForExistence(timeout: 10)
        sleep(2)
        shot("\(idiom)-p5-08-wallpaper")
    }

    // MARK: phase 6: iPad, keyboard and accessibility

    @MainActor func testSplitView() throws {
        // portrait: turning the simulator here would turn the pictures of the tests after it
        // (the App Store set has the landscape pictures)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the sidebar is for iPad")
        let app = launch("2026-12-12T08:30:00", extra: ["-SOI_PLAYING", "YES"], waitFor: { $0.staticTexts["Assalamu alaikum"].firstMatch })
        shot("\(idiom)-p6-01-split-home")
        // the sidebar rows: tapped by their place, as a finger would
        for (name, file) in [("Archive", "p6-02-split-archive"), ("Quotes", "p6-03-split-quotes")] {
            let row = app.descendants(matching: .any)["sidebar-\(name)"].firstMatch
            if row.waitForExistence(timeout: 5) {
                row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                sleep(3)
                shot("\(idiom)-\(file)")
            }
        }
        // the article: a long page, so no questions to the screen, only a picture once it has settled
        let reading = XCUIApplication()
        reading.launchArguments = ["-SOI_UITEST", "YES", "-SOI_NOW", "2026-12-12T09:00:00", "-SOI_SEED", "YES", "-SOI_DARK", "NO",
                                   "-SOI_PLAYING", "YES", "-SOI_OPEN", "article"]
        reading.launch()
        _ = reading.wait(for: .runningForeground, timeout: 25)
        sleep(8)
        shot("\(idiom)-p6-04-split-reading")
    }

    @MainActor func testLargestText() {
        let big = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        _ = launch("2026-12-12T09:00:00", extra: big + ["-SOI_OPEN", "issue"], waitFor: issueTabs)
        sleep(1)
        shot("\(idiom)-p6-05-issue-largest-text")
        _ = launch("2026-12-12T09:00:00", extra: big + ["-SOI_OPEN", "profile", "-SOI_ACCOUNT", "YES"], waitFor: { $0.staticTexts["My reading"].firstMatch })
        shot("\(idiom)-p6-06-profile-largest-text")
        _ = launch("2026-12-12T09:00:00", extra: big + ["-SOI_PLAYING", "YES", "-SOI_OPEN", "player"], waitFor: { $0.buttons["Close the player"].firstMatch })
        shot("\(idiom)-p6-07-player-largest-text")
    }
}
