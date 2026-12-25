# 日本駅マップ · Japan Station Map for iPhone

The iPhone app, written in Swift and SwiftUI on Apple Maps. What it does is in the [main README](../../README.md).

## Screens

<p align="center">
  <img src="../../docs/screenshots/iphone/map.webp" width="150" alt="The map around Kyoto: JR lines in their own colors, nearby temples and shrines, and a card for Kyōto Station">
  <img src="../../docs/screenshots/iphone/station.webp" width="150" alt="Nara Station: a photo, the opening year 1890 and its three JR lines">
  <img src="../../docs/screenshots/iphone/history.webp" width="150" alt="The history of Kyōto Station: an introduction and a timeline that starts in 1877">
  <img src="../../docs/screenshots/iphone/explore.webp" width="150" alt="Things to do near Saga-Arashiyama Station: a map, filters and photo cards with walking times">
</p>

<p align="center">
  <img src="../../docs/screenshots/iphone/place.webp" width="150" alt="Ujigami Shrine: photos, a button to open it in Google Maps, the walk from the station and its history">
  <img src="../../docs/screenshots/iphone/line.webp" width="150" alt="The Yamanote Line: its loop drawn on a dark map, with the official lines it is made of">
  <img src="../../docs/screenshots/iphone/search.webp" width="150" alt="Search results for &quot;kyoto&quot;: stations, lines and places">
  <img src="../../docs/screenshots/iphone/map-japanese.webp" width="150" alt="The same map with the app in Japanese">
</p>

The app follows the language of the phone, Japanese or English. The photos in these pictures are credited in [THIRD-PARTY.md](../../THIRD-PARTY.md#screenshots).

## Requirements

- Xcode 16 or later to build and run. Uploads to App Store Connect need Xcode 26 or later
- iOS 18.0 or later

## Build and run

From the root of the repository:

```sh
open apps/ios/JRStationsMap.xcodeproj
```

Pick an iPhone simulator and press Run. To run on a device, set your team under Signing & Capabilities.

To build from the command line:

```sh
xcodebuild -project apps/ios/JRStationsMap.xcodeproj -scheme JRStationsMap \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

## Layout

```
JRStationsMap.xcodeproj   Xcode project
JRStationsMap/            App sources, asset catalog and fonts
JRStationsMapTests/       Unit, integration and snapshot tests (Swift Testing, XCTest)
JRStationsMapUITests/     UI tests (XCUITest)
.swiftlint.yml            SwiftLint rules
.swift-format             Formatting rules
.periphery.yml            Dead code detection
.prefire.yml              Snapshot tests made from the previews
```

The station database is not in this folder. The project bundles `database/jr-stations.sqlite` from the root of the repository, the same file the Android app bundles.

## Checks

`scripts/verify.sh`, run from the root on a Mac, runs the checks of this app that CI runs. See [docs/quality-pipeline.md](../../docs/quality-pipeline.md).

## More about the app

- [Components, previews and snapshot tests](../../docs/components-and-snapshots.md)
- [Localization](../../docs/localization.md)
- [Location](../../docs/location.md)
- [Accessibility and app size](../../docs/accessibility-and-size.md)
- [Privacy manifest](../../docs/privacy-manifest.md)
