import AppIntents

// The play and pause actions behind the widgets' buttons and the Control Center control. They are built
// into both the app and the widget extension; as audio-playback intents the system runs them in the
// app, which is where the player lives (AppHub), so the widget's copy never plays anything itself.

struct TogglePlaybackIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource { "Play or pause Spirit of Islam" }
    static var description: IntentDescription { IntentDescription("Plays or pauses the article you were listening to.") }
    static var isDiscoverable: Bool { false }

    init() {}

    func perform() async throws -> some IntentResult {
        #if !SOI_WIDGET
        await AppHub.toggle()
        #endif
        return .result()
    }
}

/// the Control Center and Lock Screen control: on plays, off pauses
struct SetPlayingIntent: SetValueIntent, AudioPlaybackIntent {
    static var title: LocalizedStringResource { "Play Spirit of Islam" }
    static var description: IntentDescription { IntentDescription("Plays or pauses Spirit of Islam.") }
    static var isDiscoverable: Bool { false }

    @Parameter(title: "Playing")
    var value: Bool

    init() {}

    func perform() async throws -> some IntentResult {
        #if !SOI_WIDGET
        await AppHub.setPlaying(value)
        #endif
        return .result()
    }
}

/// the Listen button on the latest issue widget
struct PlayIssueIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource { "Listen to an issue" }
    static var isDiscoverable: Bool { false }

    @Parameter(title: "Issue")
    var slug: String

    init() {}

    init(slug: String) {
        self.slug = slug
    }

    func perform() async throws -> some IntentResult {
        #if !SOI_WIDGET
        _ = await AppHub.playIssue(slug)
        #endif
        return .result()
    }
}
