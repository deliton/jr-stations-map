# Accessibility, contrast, text size and app size

This page is about the iPhone app. Source paths without a root, such as `App/` or `Screens/`, are inside `apps/ios/JRStationsMap/`.

Rules every screen follows. The tests named here enforce them where a test can.

## Contrast

- Text reaches 4.5:1 against what it sits on, in light and dark mode. Icons and other graphics reach 3:1.
- `ContrastTests` checks every text token on every page surface (`bg-page`, `surface`, `surface-secondary`), the on-dark tokens on `ink-surface` and `chrome-button`, buttons, pins and icons, in both modes. A new pair of colours that carries text goes into `ContrastTests.pairs`.
- `text-muted` is darker than in the first design (`#616D85` light, `#848FA5` dark): the old `#9AA3B5` was 2.5:1 on white.
- White text never sits on the plain `accent` blue (3.7:1). Text-bearing fills use `accent-strong` (`#0F6CFF`, 4.6:1). `accent` stays for icons and strokes, where 3:1 is enough.
- Line colours come from the data and range from navy to yellow. Never put text on `line.color` directly: use `line.badge` (`LineSwatch`), which gives a fill and a label colour. The label is white when the line colour, darkened by at most 30% toward ink, reaches 4.5:1 with white. Otherwise the label is ink on the unchanged colour (yellow, light green, pink). `everyLineBadgeInTheBundledDataIsReadable` checks all lines in the bundled database.
- Pin and chip icons use `PinLayer.onTint` (ink on the yellow `sights` tint, white on `history`).

## Text size (Dynamic Type)

- Text styles scale with the user's text size. Each `JRTextStyle` has a `scale` that says which system style it grows like: titles like `.title`, headings like `.title3`, body text like `.body`, captions like `.caption`. The `label` style grows like body text: as a caption it drew about a point smaller when its text was joined from several pieces (the walk distance on place cards). Line spacing and letter spacing grow with the text. At the default size every style keeps its design size and spacing exactly (`TextScalingTests`).
- Fixed heights are minimum heights: `.frame(minHeight:)`, never `.frame(height:)`, on anything that holds text. Buttons wrap to two lines instead of truncating.
- At accessibility sizes (`dynamicTypeSize.isAccessibilitySize`) side-by-side layouts stack: `StatGrid`, `KeyValueList`, and the onboarding screen, which drops its decorative map and scrolls. Use `AnyLayout(VStackLayout(...))` against `AnyLayout(HStackLayout(...))` so the children keep their identity.
- `FlowLayout` proposes the row width to each item, so a long name wraps instead of running off the screen.
- The sheets over the map take at most three quarters of the screen (`SheetPull.tallest`). At accessibility sizes their content scrolls (`SheetScroll`), and the town sheet keeps its title and close button above the part that scrolls. A pull down inside that text closes the sheet only when the text is at its top; anywhere else it scrolls. The bar at the top always pulls the sheet.
- `LargeTextPreviews.swift` renders components, the map sheets, onboarding and the station screen at `.accessibility3`, and the map sheets also at the largest size. Its snapshot references show how they lay out. Add a `Large text · ...` preview for each new screen.

## VoiceOver

- Every control has a spoken label from the String Catalog, never only an icon.
- On/off chips carry `.isToggle` plus `.isSelected` when on. The segmented control is a tab bar (`.isTabBar`) whose selected segment is `.isSelected`.
- Expand/collapse buttons say "Expanded" or "Collapsed" (`展開`, `折りたたみ`), not "open"/"closed", which sounds like opening hours.
- Arrows drawn as text (`← 京都方面`) get an `accessibilityLabel` without the arrow, or VoiceOver reads "left arrow".
- The name in the other language (`京都` under `Kyoto`) is hidden from VoiceOver, because the current voice mispronounces it.
- Section and screen titles carry `.isHeader`. Back is read first: `ScreenChrome` puts an element that only VoiceOver sees, with the button's name, place and action, before the page (`accessibilitySortPriority(1)`), and the button itself on top of the page, so Back is read again at the end. Do not put the sort priority on the button itself: on iOS 27, once the page has scrolled, a UI test's tap on the button then lands on its rounded corner and reaches the page behind it. `StationScreenUITests` checks the order and `StationStepperUITests` taps the button after a scroll.
- Groups that read as one thing (stat tiles, key/value rows, line badges, credits) use `.accessibilityElement(children: .combine)`.
- The map status line has `.updatesFrequently`, so VoiceOver reads the new count when it changes.
- The bar at the top of the station sheet is a button named "Deselect station", so nobody needs to drag the sheet down. "Open station" does the same as dragging it up.
- Each station photo in the hero pager is an image element named "Photo 2 of 5", so VoiceOver can page through them.

## Language of numbers, dates and lists

The app shows Japanese on a Japanese phone and English everywhere else. Formatters follow the same rule: `AppRoot` sets `\.locale` to `AppLanguage.locale()`, the app's language with the phone's region. A German phone gets English lists and dates (`Kyoto and Osaka`), not German ones in an English screen.

## App size

Noto Sans JP ships cut down to the characters the app can show. The full fonts live in `fonts/` (not in the app). `scripts/data/fonts.py` writes the cut fonts into `apps/ios/JRStationsMap/Resources/Fonts/` from:

- every character of JIS X 0208 (6,879 kana, kanji and symbols: the everyday Japanese character set),
- every character in the Japanese and kana columns of the bundled database,
- every character in the String Catalogs and the Swift sources.

| Font | Before | After |
| --- | --- | --- |
| NotoSansJP-Bold.ttf | 5,761,624 bytes | 2,641,572 bytes |
| NotoSansJP-Medium.ttf | 5,763,384 bytes | 2,640,692 bytes |

The glyphs, metrics and features of the kept characters are unchanged, so text looks the same. A character outside the cut would fall back to the system Japanese font. `FontCoverageTests` fails if the bundled data has a character the cut fonts don't draw: then run

```sh
pip install fonttools==4.69.1
python3 scripts/data/fonts.py
```

and commit the two fonts. The script is deterministic: the same inputs give the same bytes.

The script also writes `fonts/NotoSansJP-coverage.txt`, the code points both full fonts draw. `scripts/data/build_db.py` uses it for photo captions from Wikimedia Commons: it removes MediaWiki strip markers (`UNIQ--…-QINU`) and invisible format characters from both captions, and leaves out a Japanese caption that still has a character Noto Sans JP can't draw, such as Korean text or a stray sign. The app then falls back to the English caption. If the fonts are not the problem, the caption is: fix the data, not the test.

## Offline

- Stations, lines, places, history and search come from the bundled SQLite database and work with no network.
- Photos come from Wikimedia Commons through `PhotoStore`. A saved photo shows straight from the device while it is fresh. When it is out of date and the download fails (offline), the saved copy still shows. A photo never downloaded shows the placeholder with the icon of its place, and is tried again when the connection comes back or the person returns to the app (`PhotoRetry`).
