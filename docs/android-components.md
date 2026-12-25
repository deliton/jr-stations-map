# Android components, previews and screenshot tests

The design system of the Android app lives in `apps/android/core/design`. It holds the same tokens and components as `apps/ios/JRStationsMap/DesignSystem`, written in Jetpack Compose without Material, and it is held to the iPhone app's own snapshots.

## Where things come from

| Android | iPhone |
| --- | --- |
| `JRColor`, `JRIcons` | the color sets and SVG icons in `Assets.xcassets` |
| `JRTextStyle`, `Space`, `Radius`, `Size`, `JRShadow`, `Motion` | the files with those names in `DesignSystem/Foundations` and `Animation` |
| `res/values`, `res/values-ja` | `Localizable.xcstrings`, word for word |
| the eight fonts | `apps/ios/JRStationsMap/Resources/Fonts`, copied by the build from the folder that `jr.fonts` in `gradle.properties` names, so git keeps one copy |

Unit tests read the iPhone files and fail when a color or a text differs.

## Previews

`DesignPreviews.all` lists the previews. A preview has the name of the iPhone's `#Preview`, so its picture in `src/test/snapshots` has the file name of the iPhone's reference in `apps/ios/JRStationsMapTests/__Snapshots__/PreviewTests.generated`, at the same 375 by 3x size. Put the two side by side when a component changes on either side. `PreviewTests` draws and compares them all, and `ComponentCatalog` shows them inside the app with a search by name. The previews named Japanese are drawn with the phone set to Japanese, and the catalog lists them only then.

To add one, add it to a list in `DesignPreviews`, record its picture as the Android README says, and compare it with the iPhone's.

## What makes the pictures match

- **Line height**: `LineFrame` gives a text the height SwiftUI gives it: the font's own ascent and descent for each line, the design's spacing only between lines, rounded up once.
- **Large text**: a style grows by the line height of the system style it follows, rounded to whole points, as `UIFontMetrics` does. `JRTextScale` has the table.
- **Line breaks**: a name may break after a hyphen between letters, a web address after a slash, and a text that may shrink does so before a word is cut. A text of two lines keeps two words, or four Japanese characters, on the last one unless it has a limit of lines (`LastLine`).
- **Rows with a spacer**: an empty `Spacer` in an iPhone row adds the row's gap twice, so the text before it keeps that much more room.
- **Shadows**: SwiftUI draws the shadow of each part of a view, also onto the parts below it. `jrShadow`, `ringShadow` and `castShadow` do the same part by part.
- **Corners**: `ContinuousShape` draws the iPhone's continuous corners.

## What stays different

- Regular Japanese text uses the phone's own Japanese font on both systems, so its strokes differ.
- With animations turned off on the phone, Android ends every animation at once, also the short fade the iPhone keeps.
