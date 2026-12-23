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

    @Test(arguments: ["Localizable", "InfoPlist"])
    func everyKeyCarriesItsJapaneseText(catalog: String) throws {
        for (key, entry) in try StringCatalog.load(catalog).strings {
            let japanese = entry.localizations?["ja"]?.stringUnit
            #expect(japanese?.state == "translated", "\(key) has no Japanese text")
            #expect(japanese?.value.isEmpty == false, "\(key) has an empty Japanese value")
        }
    }

    @Test func theAppShipsEveryJapaneseText() throws {
        let bundle = try AppStrings.bundle("ja")
        for (key, entry) in try StringCatalog.load("Localizable").strings {
            guard let value = entry.localizations?["ja"]?.stringUnit?.value else { continue }
            #expect(bundle.localizedString(forKey: key, value: "missing", table: nil) == value, "\(key)")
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

    @Test func theAppIsWrittenInJapaneseAndFallsBackToEnglish() {
        #expect(Bundle.main.developmentLocalization == "en")
        #expect(Set(Bundle.main.localizations).isSuperset(of: ["ja", "en"]))
    }

    @Test(arguments: [
        ("ja", "日本駅マップ", "日本駅マップ"),
        ("en", "Station Map", "Japan Station Map"),
    ])
    func theHomeScreenAndTheSplashShowTheAppsName(language: String, homeScreen: String, splash: String) throws {
        let bundle = try AppStrings.bundle(language)
        let label = bundle.localizedString(forKey: "CFBundleDisplayName", value: "missing", table: "InfoPlist")
        #expect(label == homeScreen)
        #expect(bundle.localizedString(forKey: "日本駅マップ", value: "missing", table: nil) == splash)
    }

    @Test func theAppHasTheIdentifierTheStoreWillKeep() {
        #expect(Bundle.main.bundleIdentifier == "com.delitonjunior.JapanStationMap")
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
    func searchSummaryIsPluralInEnglish(count: Int, expected: String) {
        #expect(AppStrings.searchSummary(query: "Kyo", count: count, locale: "en_US") == expected)
    }

    @Test func searchSummaryReadsNaturallyInJapanese() {
        #expect(AppStrings.searchSummary(query: "京", count: 4, locale: "ja_JP") == "「京」の検索結果 4件")
    }

    @Test func yearRangesKeepTheirOrderInEnglish() throws {
        #expect(try AppStrings.format("%@〜%@年", language: "en", "1467", "1477") == "1467–1477")
    }
}

struct LocalizedTextTests {
    private let kyoto = LocalizedText(japanese: "京都", english: "Kyoto")

    @Test(arguments: ["en", "en_US", "en_GB", "en_JP", "fr_FR", "pt_BR", "zh_Hans_CN"])
    func everyNonJapaneseLocaleReadsTheEnglishName(identifier: String) {
        let locale = Locale(identifier: identifier)
        #expect(kyoto.resolved(for: locale) == "Kyoto")
        #expect(kyoto.counterpart(for: locale) == "京都")
    }

    @Test(arguments: ["ja", "ja_JP", "ja_US"])
    func japaneseLocalesReadTheJapaneseName(identifier: String) {
        let locale = Locale(identifier: identifier)
        #expect(kyoto.resolved(for: locale) == "京都")
        #expect(kyoto.counterpart(for: locale) == "Kyoto")
    }
}
