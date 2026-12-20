# Localization

Japanese is the app's base language. English is a translation of it.

## Interface text

- The project's development region is `ja`, and the known regions are `ja`, `en` and `Base`.
- `JRStationsMap/Localization/Localizable.xcstrings` is a String Catalog with `sourceLanguage` `ja`. Its keys are the Japanese text written in Swift, for example `Text("最寄り駅")` or `JRButton(title: "駅の詳細")`. Each key has an English translation marked as translated.
- Components take `LocalizedStringKey` for their labels, so a literal passed to them goes through the catalog.
- Counts use the catalog's plural variations in English (`%lld語`, `%lld駅先`, and the search summary, which uses a substitution for its count).
- Numbers, years and distances are formatted for the view's locale: `YearSpan` for years and year ranges, `TravelDistance` for metres, kilometres, walking minutes and stops.
- `InfoPlist.xcstrings` translates the home screen name (`CFBundleDisplayName`, `JR駅マップ` in Japanese, `JR Stations` in English).
- The home screen is the station map. Its status line comes from `MapStatus.text`, a `LocalizedStringKey`. A `LocalizedStringResource` was tried first and resolved to English on a French device, so interface text stays on `LocalizedStringKey`, which falls back to Japanese.
- Accessibility identifiers (`map.status`, `map.station.<id>`) are never localized.

## Data

Names and descriptions of stations, lines, places and history are data, not interface text, and will come from the database with a Japanese and an English value. In the app they are `LocalizedText(japanese:english:)`.

- `resolved(for:)` gives the English value when the locale's language is English, and the Japanese value for every other language.
- `counterpart(for:)` gives the other one. Station and place titles show the resolved name large and the counterpart small: `京都 Kyoto` in Japanese, `Kyoto 京都` in English.
- The map reads station names straight from the database with `StationLanguage`: `name_en` when the first supported preferred language is English, `name_ja` otherwise, each falling back to the other when it is empty.
- Views read the locale from `@Environment(\.locale)`, so previews and tests can switch language with `.environment(\.locale, ...)`.

## Fallback

A device whose languages include neither Japanese nor English gets Japanese, because Japanese is the development region. `LocalizedText` follows the same rule. `LocalizationUITests` opens the map in Japanese, English and French and checks the status line and the name of Kyoto station.

## Adding text

1. Write the Japanese text in Swift.
2. Add the key to `Localizable.xcstrings` with its English translation, or let Xcode add it on build and translate it there.
3. `LocalizationTests` fails if a key has no translated English value.
4. Add or update a `Japanese · ...` preview in `DesignSystem/Preview/JapanesePreviews.swift` when the text appears on a component, and record its snapshot.
