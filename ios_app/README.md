# Spirit of Islam for iPhone and iPad

The native Swift and SwiftUI app (iOS 26). The Flutter app in `flutter_app/` is the reference for every
screen, colour and wording; this app follows it with Apple's own components.

## Build it on a Mac

```sh
python3 site/build_site.py            # the website build: the app reads its content from it
python3 ios_app/tool/sync_content.py  # copies the content and Cita Pro into ios_app/SOI (not kept in git)
brew install xcodegen
cd ios_app && xcodegen generate       # makes SOI.xcodeproj from project.yml
open SOI.xcodeproj
```

## On GitHub

`.github/workflows/soi-ios.yml` builds it on a Mac runner for every push to `ios` or `main`, runs the tests,
and keeps screenshots of the iPhone and iPad screens as the artifact `soi-ios-screenshots`. It also makes
the App Store screenshots (6.9-inch iPhone, 13-inch iPad, status bar at 9:41) as `soi-app-store-screenshots`. When the four
App Store Connect secrets are set (listed at the top of the workflow), it also uploads each build to TestFlight.

## Layout

- `SOI/App`: the app, navigation, the hub that Siri, widgets and links reach, the widget bridge and the tips
- `SOI/Intents`: Siri and Shortcuts (App Intents and App Shortcuts)
- `Shared`: built into both the app and the widgets: the theme (colours, fonts, motion), the widget snapshot,
  the widget faces and the play/pause intents
- `SOIWidgets`: the widget extension (quote of the day, continue listening, latest issue, reading streak,
  and the Play Spirit of Islam control). It reads what the app writes into the App Group
  `group.in.co.spiritofislam.app`; both App IDs need that App Group.
- `SOI/Data`: the bundled content, what the app remembers, and helpers shared with the website
- `SOI/UI`: the screens (Home, menu, and the rest phase by phase)
- `SOI/Resources`: app icon, the pigeon logo and the SOI mark from `site/brand`, Plus Jakarta Sans (OFL)
- `SOITests`, `SOIUITests`: unit tests and the screenshot tests
- `AppStore`: the App Store listing text, the App Privacy answers and a draft privacy policy

## iPad and keyboard

On iPad (and any wide window) the four sections and every place to read sit in a sidebar
(`UI/Root/SplitRoot.swift`); narrow windows get the iPhone tab bar. With a keyboard: ⌘1 to ⌘4 for the
sections, ⌘F search, ⇧⌘L the latest issue, ⇧⌘Q quotes, ⇧⌘T topics, ⌥⌘P play or pause, ⌥⌘← and ⌥⌘→
fifteen seconds back or on, ⇧⌥⌘→ the next article, ⌥⌘O the player. Hold ⌘ to see them all.
