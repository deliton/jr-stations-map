import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

struct ColorPair: CustomTestStringConvertible {
    let foreground: ColorResource
    let background: ColorResource
    let name: String
    var minimum = Contrast.text

    var testDescription: String { name }

    static func text(_ foreground: ColorResource, on background: ColorResource, _ name: String) -> ColorPair {
        ColorPair(foreground: foreground, background: background, name: name)
    }

    static func graphic(_ foreground: ColorResource, on background: ColorResource, _ name: String) -> ColorPair {
        ColorPair(foreground: foreground, background: background, name: name, minimum: ContrastTests.graphics)
    }
}

struct ContrastTests {
    static let graphics = 3.0

    static let pageText: [(ColorResource, String)] = [
        (.ink, "ink"), (.textBody, "text-body"), (.textLabel, "text-label"), (.textSecondary, "text-secondary"),
        (.textMuted, "text-muted"), (.historyText, "history-text"),
    ]
    static let pages: [(ColorResource, String)] = [
        (.bgPage, "bg-page"), (.surface, "surface"), (.surfaceSecondary, "surface-secondary"),
    ]
    static let darkText: [(ColorResource, String)] = [
        (.onDark, "on-dark"), (.onDarkBody, "on-dark-body"), (.onDarkSecondary, "on-dark-secondary"),
        (.onDarkMuted, "on-dark-muted"), (.historyOnDark, "history-on-dark"),
    ]
    static let darkSurfaces: [(ColorResource, String)] = [
        (.inkSurface, "ink-surface"), (.chromeButton, "chrome-button"),
    ]

    static let pairs: [ColorPair] =
        pageText.flatMap { text in pages.map { .text(text.0, on: $0.0, "\(text.1) on \($0.1)") } }
        + darkText.flatMap { text in darkSurfaces.map { .text(text.0, on: $0.0, "\(text.1) on \($0.1)") } }
        + [
            .text(.textSecondary, on: .surfaceSunken, "text-secondary on surface-sunken"),
            .text(.onFloating, on: .floating, "on-floating on floating"),
            .text(.onFloatingSecondary, on: .floating, "on-floating-secondary on floating"),
            .text(.onPrimary, on: .primaryFill, "on-primary on primary-fill"),
            .text(.onColored, on: .accentStrong, "on-color on accent-strong"),
            .text(.onSights, on: .sights, "on-sights on sights"),
            .graphic(PinLayer.history.onTint, on: PinLayer.history.tint, "history pin icon"),
            .graphic(PinLayer.sights.onTint, on: PinLayer.sights.tint, "sights pin icon"),
            .graphic(.accent, on: .floating, "accent icon on floating"),
            .graphic(.textLabel, on: .surfaceSunken, "recent search icon"),
        ]

    static func rgb(_ resource: ColorResource, _ style: UIUserInterfaceStyle) -> SRGB {
        let color = UIColor(resource: resource).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return SRGB(red: red, green: green, blue: blue)
    }

    static func hex(_ color: SRGB) -> [Int] {
        [color.red, color.green, color.blue].map { Int(($0 * 255).rounded()) }
    }

    static func bundledLineColors() throws -> [String?] {
        let connection = try SQLiteConnection(url: StationDatabase.bundledURL())
        return try connection.rows("SELECT DISTINCT color FROM line") { $0.optionalText(0) }
    }

    @Test(arguments: pairs)
    func textAndIconsStandOutInLightAndDarkMode(pair: ColorPair) {
        for style in [UIUserInterfaceStyle.light, .dark] {
            let ratio = Self.rgb(pair.foreground, style).contrast(with: Self.rgb(pair.background, style))
            #expect(ratio >= pair.minimum, "\(pair.name) is \(ratio):1 in \(style == .dark ? "dark" : "light") mode")
        }
    }

    @Test func contrastFollowsTheWCAGFormula() {
        #expect(SRGB.white.contrast(with: SRGB(red: 0, green: 0, blue: 0)) == 21)
        #expect(abs(SRGB.white.contrast(with: SRGB(hex: 0x777777)) - 4.48) < 0.01)
        #expect(SRGB(hex: 0x0B1220) == SRGB.ink)
        #expect(Self.hex(Self.rgb(.ink, .light)) == Self.hex(.ink))
    }

    @Test func everyLineBadgeInTheBundledDataIsReadable() throws {
        let colors = try Self.bundledLineColors()
        #expect(colors.count > 100)
        for hex in colors {
            let swatch = LineColor.swatch(hex)
            let ratio = swatch.label.contrast(with: swatch.fill)
            #expect(ratio >= Contrast.text, "line colour \(hex ?? "none") gives \(ratio):1")
        }
    }

    @Test func badgesKeepTheirColourAndOnlyDarkenALittle() {
        let yellow = LineColor.swatch("FFD400")
        #expect(yellow.label == .ink)
        #expect(yellow.fill == SRGB(hex: 0xFFD400))
        let blue = LineColor.swatch("1E88FF")
        #expect(blue.label == .white)
        #expect(blue.fill != SRGB(hex: 0x1E88FF))
        #expect(blue.fill == SRGB(hex: 0x1E88FF).mixed(with: .ink, amount: 0.2))
        let navy = LineColor.swatch("003399")
        #expect(navy == LineSwatch(SRGB(hex: 0x003399)))
        #expect(navy.fill == SRGB(hex: 0x003399))
        #expect(LineColor.swatch(nil).label == .white)
    }

    @Test(arguments: [
        (RailLine.kyoto, ColorResource.lineKyoto), (.biwako, .lineBiwako), (.sagano, .lineSagano), (.nara, .lineNara),
        (.shinkansen, .lineShinkansen),
    ])
    func sampleLinesUseTheirDesignColour(line: RailLine, resource: ColorResource) {
        #expect(Self.hex(LineSwatch(Self.rgb(resource, .light)).fill) == Self.hex(line.badge.fill))
    }
}
