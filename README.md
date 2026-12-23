# 日本駅マップ · Japan Station Map

An iPhone app with an interactive map of the JR stations in Japan, in Japanese and English. Pick a station to see photos, the lines that stop there, its history, and places to visit nearby.

> Status: version 1.0, being prepared for the App Store.

## What it does

- **Map:** the JR stations and lines on Apple Maps, in the lines' own colors, with temples, shrines, castles, museums, gardens, viewpoints and food around them. It opens on the nearest station when the location is allowed, and on Kyoto when it is not.
- **Station:** photos, opening year, and each line with its previous and next stops.
- **History:** a timeline of the station and its town, with a glossary.
- **Explore:** places near the station, with the walk or the ride to each one.
- **Line:** the route drawn from the real track, and all its stops.
- **Search:** stations, lines and places, in Japanese or romaji.

There is no account, no ads and no analytics, and the location stays on the phone. The station database ships inside the app. The map and the photos need a connection, and photos already seen are kept on the phone for a while.

## Requirements

- Xcode 16 or later to build and run. Uploads to App Store Connect need Xcode 26 or later
- iOS 18.0 or later

## Getting started

```sh
git clone https://github.com/deliton/jr-stations-map.git
cd jr-stations-map
open JRStationsMap.xcodeproj
```

Pick an iPhone simulator and press Run. To run on a device, set your team under Signing & Capabilities.

To build from the command line:

```sh
xcodebuild -project JRStationsMap.xcodeproj -scheme JRStationsMap \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

## Project layout

```
JRStationsMap.xcodeproj   Xcode project
JRStationsMap/            App sources, asset catalog and the station database
JRStationsMapTests/       Unit and integration tests (Swift Testing)
JRStationsMapUITests/     UI tests (XCUITest)
data/                     The station, line and place data the database is built from
fonts/                    The complete fonts the bundled ones are cut from
quality/                  Quality thresholds and the file to UI test map
scripts/                  Data scripts, and local and CI quality scripts
docs/                     Project documentation
```

## Quality checks

Every pull request runs formatting, linting, complexity, duplication, secret scanning, the build with warnings as errors, unit tests with a coverage gate, dead code detection and the UI tests that cover the files it changes. A single "Quality gate" check summarises them. The full UI suite runs on every push to `main` and every night on three simulators.

Run the same checks locally with `scripts/verify.sh`. How it all works, with diagrams, is in [docs/quality-pipeline.md](docs/quality-pipeline.md). Contributors, including coding agents, follow [AGENTS.md](AGENTS.md).

## License

Copyright (c) 2026 Deliton Junior. The code and the design are under the [PolyForm Strict License 1.0.0](LICENSE). The source is here to read, and it is not open source:

- You may run it for noncommercial purposes, as the license defines them.
- You may not distribute it, change it or make new works based on it. That includes publishing it on the App Store, as it is or modified.
- Anything else needs written permission from Deliton Junior.

This is a summary; the [LICENSE](LICENSE) file is what counts. The station data, texts, photo records and fonts come from others and keep their own licenses, listed in [THIRD-PARTY.md](THIRD-PARTY.md).
