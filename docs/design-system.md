# Design system

The tokens and components in `JRStationsMap/DesignSystem` come from the JR stations design canvas. The canvas had screens but no saved design system, so the values below were read off the screens and named here.

Run the app with the launch argument `-designCatalog` to open the catalog screen, which shows every token and component. Each component file also has an Xcode preview. Add `-pauseMotion` to freeze the looping animations (pulse rings, spinner, skeleton shimmer); the UI tests use it, because XCUITest waits for the app to go idle and a running animation keeps it busy.

## Tokens

| Group | Type | What it holds |
| --- | --- | --- |
| Colours | `JRPalette` | 34 colours: light surfaces, dark and map surfaces, text on light and dark, accents, overlays |
| Rail lines | `JRRailLine` | Kyoto, Biwako, Sagano, Nara, Tōkaidō Shinkansen and Gakkentoshi lines, with tint, gradient and Japanese name |
| Place categories | `JRPlaceCategory` | Temple, view, museum, food, with tint, text colour and icon |
| Gradients | `JRGradients` | Timeline bar, eight timeline eras, the "now" gradient |
| Typography | `JRTextStyle` | 34 styles in Space Grotesk (display), Inter (interface) and Noto Sans JP (Japanese), each scaling with Dynamic Type |
| Spacing | `JRSpacing` | `space2` to `space40` |
| Corner radius | `JRRadius` | `radius2` to `radius24` |
| Icon sizes | `JRIconSize` | `xSmall` 12 to `xxLarge` 22 |
| Strokes | `JRStroke` | hairline, outline, focus, marker, ring, dot |
| Component sizes | `JRSize` | control heights, pins, station dots, tiles |
| Shadows | `JRShadow` | marker, callout, hub, glow |
| Motion | `JRMotion` | pulse, shimmer and spinner periods; every animation pauses when Reduce Motion is on |
| Icons | `JRIcon` | 27 vector icons in `Icons.xcassets`, drawn as templates so they take any colour |

Use a colour token anywhere SwiftUI takes a `ShapeStyle`, for example `.foregroundStyle(JRPalette.ink)`, and a text style with `.jrTextStyle(.body)`.

## Components

- Buttons: `JRButton` (primary, secondary, inverse, outline, accent; compact, regular, large), `JRButtonStyle`, `JRIconButton`, `JRSearchBarButton`
- Selection: `JRSegmentedControl`, `JRFilterBar`, `JRLayerToggle`
- Labels: `JREyebrow`, `JRSectionHeader`, `JRBilingualTitle`, `JRLineBadge`, `JRLineSwatch`, `JRLineStripe`, `JRCategoryIcon`, `JRCategoryBadge`, `JRPill`, `JRPhotoCounter`, `JRPageDots`
- Cards and rows: `JRListGroup`, `JRLineRow`, `JRStatTile`, `JRStatRow`, `JRIconTile`, `JRNavigationCard`, `JRInfoRow`, `JRGlossaryCard`, `JRTextCard`
- Photos and places: `JRPhotoSlot`, `JRPhotoThumbnail`, `JRWalkTime`, `JRPlaceCard`
- Search: `JRSearchField`, `JRSearchResultRow`, `JRSearchSectionHeader`, `JRRecentSearchRow`, `JRLoadingStatus`, `JRSpinner`, `JRSkeletonRow`, `JREmptyState`, `JRResultsCount`
- Timeline: `JRTimeline`, `JRTimelineDot`, `JRTodayCard`, `JRNowNode`, `JRPulseRing`
- Sheet: `JRBottomSheet`, `JRGrabber`, `JRDistanceSummary`
- Map: `JRMapBackdrop`, `JRPlacePin`, `JRStationDot`, `JRMapLabel`, `JRInterchangeMarker`, `JRStationLabel`, `JRNumberBadge`, `JRUserLocationMarker`, `JRCalloutCard`

## Known gaps in the design

- The design has no dark mode, so the tokens have one appearance. Map surfaces are dark and content surfaces are light, as drawn.
- `textTertiary` (#9AA3B5) on white has a contrast of 2.5:1, under the 4.5:1 that WCAG AA asks for body text. It is only used for hints and loading headers.
- White text on `accentBlue` (#2F80FF) has a contrast of 3.7:1. That passes for large text only, and the "Now" pill and accent button use it at 11 and 15 pt.

## Fonts

Inter, Space Grotesk and Noto Sans JP are bundled under the SIL Open Font License; the licence files sit next to the fonts. They are registered when the app starts (`JRFontFace.registerAll()`). The two Noto Sans JP weights add about 10.8 MB to the app.
