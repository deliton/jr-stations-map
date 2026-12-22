import CoreText
import Foundation
import Testing

@testable import JRStationsMap

struct FontCoverageTests {
    static let japaneseFonts = ["NotoSansJP-Bold", "NotoSansJP-Medium"]

    static func font(_ name: String) throws -> CTFont {
        let url = try #require(Bundle.main.url(forResource: name, withExtension: "ttf"))
        let provider = try #require(CGDataProvider(url: url as CFURL))
        let graphics = try #require(CGFont(provider))
        return CTFontCreateWithGraphicsFont(graphics, 12, nil, nil)
    }

    static func japaneseText() throws -> Set<Unicode.Scalar> {
        let connection = try SQLiteConnection(url: StationDatabase.bundledURL())
        let tables = try connection.rows("SELECT name FROM sqlite_master WHERE type = 'table'") { $0.text(0) }
        var scalars = Set<Unicode.Scalar>()
        for table in tables {
            for column in try connection.columns(of: table) where column.hasSuffix("_ja") || column.contains("kana") {
                let values = try connection.rows("SELECT \"\(column)\" FROM \"\(table)\"") { $0.optionalText(0) }
                for value in values.compactMap({ $0 }) {
                    scalars.formUnion(value.unicodeScalars)
                }
            }
        }
        return scalars.filter { $0.properties.generalCategory != .control }
    }

    static func hasGlyph(_ font: CTFont, for scalar: Unicode.Scalar) -> Bool {
        let units = Array(String(scalar).utf16)
        var glyphs = [CGGlyph](repeating: 0, count: units.count)
        return CTFontGetGlyphsForCharacters(font, units, &glyphs, units.count)
    }

    @Test(arguments: japaneseFonts)
    func theShrunkFontDrawsEveryJapaneseCharacterInTheBundledData(name: String) throws {
        let font = try Self.font(name)
        let scalars = try Self.japaneseText()
        #expect(scalars.count > 2000)
        let missing = scalars.filter { !Self.hasGlyph(font, for: $0) }
        #expect(missing.isEmpty, "\(name) has no glyph for \(String(String.UnicodeScalarView(missing.sorted())))")
    }

    @Test(arguments: japaneseFonts)
    func theShrunkFontKeepsItsNameAndDrawsCommonText(name: String) throws {
        let font = try Self.font(name)
        #expect(CTFontCopyPostScriptName(font) as String == name)
        for scalar in "京都駅ア亜Kyoto0".unicodeScalars {
            #expect(Self.hasGlyph(font, for: scalar))
        }
        #expect(!Self.hasGlyph(font, for: "😀"))
    }
}
