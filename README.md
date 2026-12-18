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
```

## License

[MIT](LICENSE)
