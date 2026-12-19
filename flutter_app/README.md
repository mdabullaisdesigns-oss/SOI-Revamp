# Spirit of Islam – Flutter app

The SOI app for Android, rebuilt in Flutter. Same screens, colours, fonts and behaviour as the current
Capacitor app in `app/`; the website and `app/` are not touched.

## Build it

```
python3 site/build_site.py              # the website build, with dist/assets/issue/<slug>.json for the app
python3 flutter_app/tool/sync_content.py  # copies issues, quotes, covers, photos, brand and fonts into flutter_app/assets
cd flutter_app && flutter run
```

`flutter_app/assets/` is made by the sync step and never kept in git.

## Screenshots

`flutter test --dart-define=SHOTS=/some/folder` draws every screen at phone size (390 × 844 at 3×)
with the real fonts, photos and content and saves PNGs there.

## Test APK

`.github/workflows/soi-flutter.yml` builds a debug APK on every push to `flutter_app/**` and puts it at
the release **flutter-test** (`soi-flutter-debug.apk`). It installs beside the current app as "SOI Flutter"
(id `in.co.spiritofislam.app.flutter`).

## Layout

- `lib/app` – theme (colours, Cita Pro + Plus Jakarta Sans), icons, navigation
- `lib/data` – bundled content (issues, articles, quotes) and what the phone remembers (same keys as the current app)
- `lib/ui` – the tab shell and the screens
- `lib/util` – the nature-photo picker (same choice as `experience.js`), quote picture, formatting
