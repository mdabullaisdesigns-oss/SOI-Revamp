import TipKit

// Small hints that show once, where the feature is, and then never again (TipKit keeps count).

struct WallpaperTip: Tip {
    var title: Text { Text("Make it your wallpaper") }
    var message: Text? { Text("Turn any quote into a picture sized for your iPhone, ready for the Lock Screen.") }
    var image: Image? { Image(systemName: "photo.on.rectangle") }
}

struct WidgetTip: Tip {
    var title: Text { Text("The quote of the day, on your Home Screen") }
    var message: Text? { Text("Touch and hold your Home Screen, tap Edit, then Add Widget, and choose Spirit of Islam.") }
    var image: Image? { Image(systemName: "square.grid.2x2") }
}

struct ListenTip: Tip {
    var title: Text { Text("Listen hands-free") }
    var message: Text? { Text("Say “Hey Siri, continue listening in Spirit of Islam”, or add Play Spirit of Islam to Control Center.") }
    var image: Image? { Image(systemName: "waveform") }
}

enum SOITips {
    static func start() {
        // the UI tests take the same screenshots every run, so they never show a tip
        if UITest.on { Tips.hideAllTipsForTesting() }
        try? Tips.configure([.displayFrequency(.daily)])
    }
}
