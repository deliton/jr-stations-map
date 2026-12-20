import Foundation
import Testing

@testable import JRStationsMap

struct LocalizationTests {
    @Test(arguments: ["Localizable", "InfoPlist"])
    func japaneseIsTheSourceLanguage(catalog: String) throws {
        #expect(try StringCatalog.load(catalog).sourceLanguage == "ja")
    }

    @Test(arguments: ["Localizable", "InfoPlist"])
    func everyKeyHasATranslatedEnglishValue(catalog: String) throws {
        let strings = try StringCatalog.load(catalog).strings
        #expect(!strings.isEmpty)
        for (key, entry) in strings {
            let units = entry.localizations?["en"]?.units ?? []
            #expect(!units.isEmpty, "\(key) has no English translation")
            for unit in units {
                #expect(unit.state == "translated", "\(key) is \(unit.state) in English")
                #expect(!unit.value.isEmpty, "\(key) has an empty English value")
            }
        }
    }

    @Test func theAppShipsEveryEnglishTranslation() throws {
        let bundle = try AppStrings.bundle("en")
        for (key, entry) in try StringCatalog.load("Localizable").strings {
            guard let english = entry.localizations?["en"], english.substitutions == nil,
                let value = english.stringUnit?.value
            else { continue }
            #expect(bundle.localizedString(forKey: key, value: "missing", table: nil) == value, "\(key)")
        }
    }

    @Test func theAppIsDevelopedInJapaneseAndTranslatedToEnglish() {
        #expect(Bundle.main.developmentLocalization == "ja")
        #expect(Set(Bundle.main.localizations).isSuperset(of: ["ja", "en"]))
    }

    @Test(arguments: [(1, "1 term"), (6, "6 terms")])
    func glossaryCountIsPluralInEnglish(count: Int, expected: String) throws {
        #expect(try AppStrings.format("%lld語", language: "en", count) == expected)
    }

    @Test(arguments: [(1, "1 stop"), (2, "2 stops")])
    func stopCountIsPluralInEnglish(count: Int, expected: String) throws {
        #expect(try AppStrings.format("%lld駅先", language: "en", count) == expected)
    }

    @Test(arguments: [(1, "1 result for “Kyo”"), (4, "4 results for “Kyo”")])
    func searchSummaryIsPluralInEnglish(count: Int, expected: String) throws {
        #expect(try AppStrings.format("「%@」の検索結果 %lld件", language: "en", "Kyo", count) == expected)
    }

    @Test func searchSummaryReadsNaturallyInJapanese() throws {
        #expect(try AppStrings.format("「%@」の検索結果 %lld件", language: "ja", "京", 4) == "「京」の検索結果 4件")
    }

    @Test func yearRangesKeepTheirOrderInEnglish() throws {
        #expect(try AppStrings.format("%@〜%@年", language: "en", "1467", "1477") == "1467–1477")
    }
}

struct LocalizedTextTests {
    private let kyoto = LocalizedText(japanese: "京都", english: "Kyoto")

    @Test(arguments: ["en", "en_US", "en_GB", "en_JP"])
    func englishLocalesReadTheEnglishName(identifier: String) {
        let locale = Locale(identifier: identifier)
        #expect(kyoto.resolved(for: locale) == "Kyoto")
        #expect(kyoto.counterpart(for: locale) == "京都")
    }

    @Test(arguments: ["ja", "ja_JP", "fr_FR", "pt_BR", "zh_Hans_CN"])
    func everyOtherLocaleReadsTheJapaneseBase(identifier: String) {
        let locale = Locale(identifier: identifier)
        #expect(kyoto.resolved(for: locale) == "京都")
        #expect(kyoto.counterpart(for: locale) == "Kyoto")
    }
}
