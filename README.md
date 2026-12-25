# 日本駅マップ · Japan Station Map

An interactive map of the JR stations in Japan, in Japanese and English. Pick a station to see photos, the lines that stop there, its history, and places to visit nearby.

<p align="center">
  <img src="docs/screenshots/iphone/map.webp" width="150" alt="The map around Kyoto: JR lines in their own colors, nearby temples and shrines, and a card for Kyōto Station">
  <img src="docs/screenshots/iphone/station.webp" width="150" alt="Nara Station: a photo, the opening year 1890 and its three JR lines">
  <img src="docs/screenshots/iphone/line.webp" width="150" alt="The Yamanote Line: its loop drawn on a dark map, with the official lines it is made of">
  <img src="docs/screenshots/iphone/explore.webp" width="150" alt="Things to do near Saga-Arashiyama Station: a map, filters and photo cards with walking times">
</p>

These are screens of the iPhone app. [Its README](apps/ios/README.md#screens) shows more.

This repository holds the app for iPhone, the app for Android and the station data they share.

| App | Folder | Status |
| --- | --- | --- |
| iPhone | [apps/ios](apps/ios/README.md) | Version 1.0, being prepared for the App Store |
| Android | [apps/android](apps/android/README.md) | In development: every screen of the iPhone app is there, not on the Play Store yet |

## What the iPhone app does

The Android app does the same, on a map drawn from OpenStreetMap instead of Apple Maps.

- **Map:** the JR stations and lines on Apple Maps, in the lines' own colors, with temples, shrines, castles, museums, gardens, viewpoints and food around them. It opens on the nearest station when the location is allowed, and on Kyoto when it is not.
- **Station:** photos, opening year, and each line with its previous and next stops.
- **History:** a timeline of the station and its town, with a glossary.
- **Explore:** places near the station, with the walk or the ride to each one.
- **Line:** the route drawn from the real track, and all its stops.
- **Search:** stations, lines and places, in Japanese or romaji.

There is no account, no ads and no analytics, and the location stays on the phone. The station database ships inside the app. The map and the photos need a connection, and photos already seen are kept on the phone for a while.

## Getting started

```sh
git clone https://github.com/deliton/jr-stations-map.git
cd jr-stations-map
```

Then follow the README of the app you want to build: [apps/ios](apps/ios/README.md) needs a Mac with Xcode, [apps/android](apps/android/README.md) needs a JDK and the Android SDK.

## Repository layout

```
apps/ios/        iPhone app: Xcode project, sources, unit tests, UI tests
apps/android/    Android app: Gradle project, one folder per module
database/        The station database, one file that both apps bundle
data/            The station, line and place data the database is built from
fonts/           The complete fonts the bundled ones are cut from
quality/         Quality thresholds and the file to UI test map
scripts/         Data scripts, and local and CI quality scripts
docs/            Project documentation
```

The database is not edited by hand. `scripts/data` builds it from `data/`, as [data/README.md](data/README.md) explains.

## Quality checks

Every pull request runs the checks of what it can affect, and a single "Quality gate" check summarises them. Everything runs every night.

- **iPhone app:** formatting, linting, complexity, duplication, the build with warnings as errors, unit and snapshot tests with a coverage gate, dead code detection, and the UI tests that cover the files it changes. The full UI suite runs on every push to `main` that touches the app, and every night on three simulators.
- **Android app:** formatting, linting, complexity, duplication, the build with warnings as errors, unit and screenshot tests with a coverage gate, and every flow walked through on an emulator.
- **Shared parts:** secret scanning, the tests of the scripts, and a check that the database matches `data/`.

How it all works, with diagrams, is in [docs/quality-pipeline.md](docs/quality-pipeline.md). Contributors, including coding agents, follow [AGENTS.md](AGENTS.md).

## License

Copyright (c) 2026 Deliton Junior. The code and the design are under the [PolyForm Strict License 1.0.0](LICENSE). The source is here to read, and it is not open source:

- You may run it for noncommercial purposes, as the license defines them.
- You may not distribute it, change it or make new works based on it. That includes publishing it on the App Store or on Google Play, as it is or modified.
- Anything else needs written permission from Deliton Junior.

This is a summary; the [LICENSE](LICENSE) file is what counts. The station data, texts, photo records, fonts and the photos inside the screenshots come from others and keep their own licenses, listed in [THIRD-PARTY.md](THIRD-PARTY.md).
