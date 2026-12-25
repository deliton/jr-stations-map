# Localization

This page is about the iPhone app. Source paths without a root, such as `App/` or `Screens/`, are inside `apps/ios/JRStationsMap/`.

Japanese is the base of the data, the sources and the code: every text is written in Japanese first and English is its translation. People see Japanese only when their phone is in Japanese; everyone else sees English.

## Interface text

- The project's development region is `en` and the known regions are `ja`, `en` and `Base`. The development region is only the fallback: it becomes `CFBundleDevelopmentRegion`, so a phone in any language other than Japanese or English gets English. The text itself is written in Japanese, as the catalogs' source language.
- `apps/ios/JRStationsMap/Localization/Localizable.xcstrings` is a String Catalog with `sourceLanguage` `ja`. Its keys are the Japanese text written in Swift, for example `Text("最寄り駅")` or `JRButton(title: "駅の詳細")`. Each key carries its Japanese text as an explicit `ja` value and an English translation, both marked as translated. The `ja` values are what puts a Japanese table in `ja.lproj`: with `en` as the development region, a key without one would show its English text on a Japanese phone.
- Components take `LocalizedStringKey` for their labels, so a literal passed to them goes through the catalog.
- Counts use the catalog's plural variations in English (`%lld語`, `%lld駅先`, and the search summary, which uses a substitution for its count).
- Numbers, years and distances are formatted for the view's locale: `YearSpan` for years and year ranges, `TravelDistance` for metres, kilometres, walking minutes and stops.
- The app is called 日本駅マップ in Japanese and Japan Station Map in English. The splash shows that name. `InfoPlist.xcstrings` translates the name under the icon (`CFBundleDisplayName`): `日本駅マップ` in Japanese, and `Station Map` in English, because the full English name is too wide for that space and iOS would cut it. The bundle ID is `com.delitonjunior.JapanStationMap`, which can no longer change once a build is uploaded to App Store Connect. The project, the targets and the repository keep `JRStationsMap`.
- The home screen is the station map. Its status line comes from `MapStatus.text`, a `String.LocalizationValue` with a Japanese key, so the model's tests can read it from the Japanese and English bundles.
- Accessibility identifiers (`map.status`, `map.station.<id>`) are never localized.

## Data

Names and descriptions of stations, lines, places and history are data, not interface text, and will come from the database with a Japanese and an English value. In the app they are `LocalizedText(japanese:english:)`.

- `resolved(for:)` gives the Japanese value when the locale's language is Japanese, and the English value for every other language.
- `counterpart(for:)` gives the other one. Station and place titles show the resolved name large and the counterpart small: `京都 Kyoto` in Japanese, `Kyoto 京都` in English.
- The map reads station names straight from the database with `StationLanguage`: `name_ja` when the first supported preferred language is Japanese, `name_en` otherwise, each falling back to the other when it is empty.
- Views read the locale from `@Environment(\.locale)`, so previews and tests can switch language with `.environment(\.locale, ...)`.
- `AppRoot` sets that locale to `AppLanguage.locale()`: the language the app shows (Japanese or English, from the bundle) with the phone's region. Lists, numbers and dates are then in the same language as the screen, also on a phone in a third language.

## Fallback

A device whose languages include neither Japanese nor English gets English, because the development region is `en`. `LocalizedText` and `StationLanguage` follow the same rule. `LocalizationUITests` opens the map in Japanese, English and French and checks the status line and the name of Kyoto station.

## Adding text

1. Write the Japanese text in Swift.
2. Add the key to `Localizable.xcstrings` with its Japanese value and its English translation.
3. `LocalizationTests` fails if a key has no Japanese value or no translated English value, or if the app does not ship either.
4. Add or update a `Japanese · ...` preview in `DesignSystem/Preview/JapanesePreviews.swift` when the text appears on a component, and record its snapshot.
