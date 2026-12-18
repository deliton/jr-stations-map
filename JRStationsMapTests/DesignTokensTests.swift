import SwiftUI
import Testing

@testable import JRStationsMap

struct DesignTokensTests {
    static func luminance(_ token: JRColorToken) -> Double {
        func channel(_ value: Double) -> Double {
            value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(token.red) + 0.7152 * channel(token.green) + 0.0722 * channel(token.blue)
    }

    static func contrast(_ first: JRColorToken, _ second: JRColorToken) -> Double {
        let values = [luminance(first), luminance(second)].sorted()
        return (values[1] + 0.05) / (values[0] + 0.05)
    }

    @Test func colorTokenSplitsHexIntoChannels() {
        let token = JRColorToken(name: "probe", hex: 0x2F80FF)
        #expect(token.red == 47.0 / 255)
        #expect(token.green == 128.0 / 255)
        #expect(token.blue == 1)
        #expect(token.hexString == "#2F80FF")
        #expect(token.opacity == 1)
    }

    @Test func opacityVariantKeepsHexAndNamesTheAlpha() {
        let scrim = JRPalette.ink.withOpacity(0.82)
        #expect(scrim.hex == JRPalette.ink.hex)
        #expect(scrim.opacity == 0.82)
        #expect(scrim.name == "ink 82%")
        #expect(JRPalette.scrim == scrim)
    }

    @Test func paletteMatchesTheDesign() {
        #expect(JRPalette.ink.hexString == "#0B1220")
        #expect(JRPalette.canvas.hexString == "#F4F6FB")
        #expect(JRPalette.accentBlue.hexString == "#2F80FF")
        #expect(JRPalette.accentRed.hexString == "#C8361C")
        #expect(JRPalette.textMuted.hexString == "#5A6478")
        #expect(JRPalette.clear.opacity == 0)
    }

    @Test func paletteGroupsHoldEveryTokenOnce() {
        let groups = JRColorGroup.all.flatMap(\.tokens)
        #expect(groups.count == 34)
        #expect(Set(groups.map(\.name)).count == groups.count)
    }

    @Test(arguments: [
        (JRPalette.ink, JRPalette.surface),
        (JRPalette.textBody, JRPalette.surface),
        (JRPalette.textStrong, JRPalette.surface),
        (JRPalette.textMuted, JRPalette.surface),
        (JRPalette.textMuted, JRPalette.canvas),
        (JRPalette.accentRed, JRPalette.surface),
        (JRPalette.onDarkBody, JRPalette.ink),
        (JRPalette.onDarkSecondary, JRPalette.ink),
        (JRPalette.onDarkMuted, JRPalette.ink),
        (JRPalette.heritageSoft, JRPalette.ink),
        (JRPalette.onDarkLabel, JRPalette.mapLand),
        (JRPalette.surface, JRPalette.darkControl),
    ])
    func textPairsMeetWCAGAAForBodyText(foreground: JRColorToken, background: JRColorToken) {
        #expect(Self.contrast(foreground, background) >= 4.5)
    }

    @Test func contrastMathMatchesKnownRatios() {
        #expect(abs(Self.contrast(JRPalette.shadow, JRPalette.surface) - 21) < 0.01)
        #expect(Self.contrast(JRPalette.surface, JRPalette.surface) == 1)
    }

    @Test func railLinesUseTheirBrandColours() {
        #expect(JRRailLine.all.count == 6)
        #expect(Set(JRRailLine.all.map(\.id)).count == 6)
        #expect(JRRailLine.kyoto.tint.hexString == "#1E88FF")
        #expect(JRRailLine.sagano.gradientStops.map(\.hexString) == ["#C964F0", "#7B2CC9"])
        #expect(JRRailLine.tokaidoShinkansen.isHighSpeed)
        #expect(JRRailLine.all.filter(\.isHighSpeed).count == 1)
        #expect(JRRailLine.gakkentoshi.onTint == JRPalette.ink)
        #expect(JRRailLine.biwako.gradientStops.isEmpty)
    }

    @Test func placeCategoriesHaveDistinctColoursAndIcons() {
        let categories = JRPlaceCategory.allCases
        #expect(categories.map(\.title) == ["Temple", "View", "Museum", "Food"])
        #expect(categories.map(\.pluralTitle) == ["Temples", "Views", "Museums", "Food"])
        #expect(Set(categories.map(\.tint)).count == 4)
        #expect(Set(categories.map(\.icon)).count == 4)
        #expect(JRPlaceCategory.view.foreground == JRPalette.ink)
        #expect(JRPlaceCategory.temple.foreground == JRPalette.surface)
    }

    @Test func timelineStepsSpreadAcrossTheEras() {
        #expect(JRGradients.timelineStep(at: 0, of: 1) == JRGradients.timelineSteps[0])
        #expect(JRGradients.timelineStep(at: 0, of: 4) == JRGradients.timelineSteps[0])
        #expect(JRGradients.timelineStep(at: 3, of: 4) == JRGradients.timelineSteps[7])
        #expect(JRGradients.timelineStep(at: 1, of: 4) == JRGradients.timelineSteps[2])
        #expect(JRGradients.timelineStep(at: -2, of: 4) == JRGradients.timelineSteps[0])
        #expect(JRGradients.timelineStep(at: 9, of: 4) == JRGradients.timelineSteps[7])
        #expect(JRGradients.timelineSteps.map(\.id).count == Set(JRGradients.timelineSteps.map(\.id)).count)
    }

    @Test func metricScalesAreSortedAndUnique() {
        for scale in [JRSpacing.scale, JRRadius.scale, JRIconSize.scale, JRStroke.scale] {
            let values = scale.map(\.value)
            #expect(values == values.sorted())
            #expect(Set(values).count == values.count)
            #expect(Set(scale.map(\.id)).count == scale.count)
        }
        #expect(JRSpacing.space16 == 16)
        #expect(JRRadius.radius18 == 18)
        #expect(JRIconSize.xLarge == 20)
        #expect(JRSize.scale.count == 13)
    }

    @Test func motionProgressWrapsWithinOnePeriod() {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        #expect(JRMotion.progress(at: start, period: JRMotion.pulse) == 0)
        let half = Date(timeIntervalSinceReferenceDate: JRMotion.spin * 10.5)
        #expect(abs(JRMotion.progress(at: half, period: JRMotion.spin) - 0.5) < 0.0001)
        #expect(JRMotion.shimmer == 1.2)
    }

    @Test func shadowsMatchTheDesign() {
        #expect(JRShadow.all.map(\.id) == ["marker", "callout", "hub", "glow"])
        #expect(JRShadow.callout.blur == 24)
        #expect(JRShadow.marker.tint.opacity == 0.45)
    }

    @Test(arguments: [
        (JRTextStyle.displayLarge, Font.TextStyle.largeTitle),
        (JRTextStyle.title, Font.TextStyle.title2),
        (JRTextStyle.body, Font.TextStyle.body),
        (JRTextStyle.secondary, Font.TextStyle.footnote),
        (JRTextStyle.caption, Font.TextStyle.caption2),
    ])
    func textStylesScaleWithTheMatchingDynamicTypeStyle(style: JRTextStyle, anchor: Font.TextStyle) {
        #expect(style.anchor == anchor)
    }

    @Test func textStyleCatalogueIsComplete() {
        let all = JRTextStyle.display + JRTextStyle.interface + JRTextStyle.japanese
        #expect(all.count == 34)
        #expect(Set(all.map(\.id)).count == all.count)
        #expect(JRTextStyle.eyebrow.isUppercase)
        #expect(JRTextStyle.body.lineSpacing == 6)
        #expect(JRTextStyle.japanese.allSatisfy { $0.face.rawValue.hasPrefix("NotoSansJP") })
    }
}
