# The map on Android

Apple Maps does not exist on Android, so `:feature:map` draws the base map with [MapLibre Native](https://github.com/maplibre/maplibre-native) and the tiles of [OpenFreeMap](https://openfreemap.org/), and dresses it to look like the muted map of the iPhone app. Everything the app itself puts on the map (lines, stations, tags, places, the Shinkansen) uses the same numbers as the Swift files of the same names in `apps/ios/JRStationsMap/Stations`.

## What draws what

| Part | Where | Why there |
| --- | --- | --- |
| Land, water, roads, names | `assets/map/style.json`, vector tiles | |
| Lines, tints, casing, glow, station dots, place pins, tags, the selected station, the person | sources and layers of the same style, filled by `MapPainter` | The map moves them itself, so they never lag behind a finger |
| Pulses, the light that runs along the Shinkansen, the callout | Compose, over the map (`MapOverlay`, `ShinkansenWindLayer`, `MapCalloutLayer`) | They animate or take a tap |
| What a screen reader finds | empty nodes over the map, `map.station.<id>` and `map.place.<id>` | The map view has no nodes of its own |

Tags, pins and the ring of the selected station are pictures of the real components: `StampPress` draws each one once and hands it to the map.

MapLibre starts a zoom only when two fingers move apart fast enough. `res/values/gestures.xml` sets that speed to zero, because the iPhone zooms at any speed. The same rule for turning the map, 40 degrees a second at some moment of the twist, is fixed in MapLibre's code and stays.

MapLibre comes in two builds. The app uses the default one, `android-sdk`, which draws with Vulkan 1.0, so a store that reads the manifest offers the app only to phones that have it. With the other one, `android-sdk-opengl` 13.8.1, the emulator showed the lines but no names, pins or selected station.

On the iPhone the name of a station disappears when it touches the frame of another mark. Here the layer `room` does that: every station, pin, the selected station and the person get an empty picture as big as that frame (`MarkRoom`), and MapLibre leaves out the names that touch one. It is in the same source as the names, and `crossSourceCollisions(false)` keeps it from hiding the names of towns, which the iPhone does not hide either.

A tap is found by `MapTouch`, not by the map, so it needs no wait for a double tap. The camera is one value, `MapSight`: `MapEngine` turns it into MapLibre's and back.

## The style

`style.json` is a template. `MapStyle` fills the colors (`"@land"`, from `MapPalette`, light or dark), the language of the names (`"@name"`) and the empty sources (`"@empty"`). It has no points of interest, like the iPhone's map. `MapStyle.ground` keeps only the base map: `GroundMap` uses it for the still maps in the places and Explore screens.

## The letters on the map

MapLibre draws Latin letters and kana from glyph files, and kanji with the phone's own font. The app bundles the glyph files, so names appear without asking another server. They come from the app's fonts, Inter and Noto Sans JP, and are made again like this, from the root of the repository:

```sh
glyphs() {
  pyftsubset "$1" --unicodes="$2" --layout-features= --output-file="/tmp/glyphs/$3.ttf"
  mkdir -p "/tmp/glyphs/$3"
  build-glyphs "/tmp/glyphs/$3.ttf" "/tmp/glyphs/$3"
}
mkdir -p /tmp/glyphs
inter=apps/ios/JRStationsMap/Resources/Fonts
glyphs $inter/Inter-SemiBold.ttf U+0020-017F,U+2010-2044 latin-semibold
glyphs $inter/Inter-Medium.ttf U+0020-017F,U+2010-2044 latin-medium
glyphs fonts/NotoSansJP-Bold.ttf U+3000-30FF,U+FF00-FFEF kana-semibold
glyphs fonts/NotoSansJP-Medium.ttf U+3000-30FF,U+FF00-FFEF kana-medium
```

`pyftsubset` comes with fonttools 4, `build-glyphs` with the npm package `fontnik` 0.7.7. `assets/map/fonts` takes the ranges 0, 256 and 8192 from the Latin folders and 12288 and 65280 from the kana ones. MapLibre stops drawing a name when a range is missing, so the Gradle task `fillGlyphRanges` adds an empty file for every other range.

## The server and the credits

The phone asks `tiles.openfreemap.org` for the tiles of the area on the screen, so that server sees the phone's address and which area it looks at. It gets no name, no account and no position of the person. OpenFreeMap is free, asks for no key and promises no uptime: when it does not answer, the app's lines and stations still draw over a plain background.

OpenStreetMap and OpenMapTiles ask for a credit that is always visible on the map. That line, `MapCredit`, is the one credit that is not in the Credits row at the end of a screen. A tap opens OpenStreetMap's copyright page.

## Tests

`HomeScreenTest` runs the whole home screen on the real `MapView`, with MapLibre's native side replaced by `PaperMap`, which keeps the camera and nothing else. What the native side draws cannot be seen there: look at it on a phone or an emulator after a change to `style.json`.
