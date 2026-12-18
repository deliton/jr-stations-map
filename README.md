# JR Stations Map

An open-source iPhone app with an interactive map of every JR station in Japan. Pick a station to see photos, a bit of its history, and things to do nearby.

> Status: early boilerplate. The app currently opens a placeholder screen.

## Requirements

- Xcode 16 or later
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
JRStationsMap/            App sources and asset catalog
JRStationsMapTests/       Unit and integration tests (Swift Testing)
JRStationsMapUITests/     UI tests (XCUITest)
quality/                  Quality thresholds and the file to UI test map
scripts/                  Local and CI quality scripts
docs/                     Project documentation
```

## Quality checks

Every pull request runs formatting, linting, complexity, duplication, secret scanning, the build with warnings as errors, unit tests with a coverage gate, dead code detection and the UI tests that cover the files it changes. A single "Quality gate" check summarises them. The full UI suite runs on every push to `main` and every night on three simulators.

Run the same checks locally with `scripts/verify.sh`. How it all works, with diagrams, is in [docs/quality-pipeline.md](docs/quality-pipeline.md). Contributors, including coding agents, follow [AGENTS.md](AGENTS.md).

## License

[MIT](LICENSE)
