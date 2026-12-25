import Foundation
import Testing

@testable import JRStationsMap

struct AppLanguageTests {
    @Test func formattersFollowTheLanguageTheAppShowsAndKeepTheRegion() {
        let locale = AppLanguage.locale(localizations: ["en"], current: Locale(identifier: "de_DE"))
        #expect(locale.language.languageCode == .english)
        #expect(locale.region == .germany)
        #expect(!LocalizedText.isJapanese(locale))
        #expect(["Kyoto", "Osaka"].formatted(.list(type: .and).locale(locale)) == "Kyoto and Osaka")
    }

    @Test func aJapanesePhoneGetsJapanese() {
        let locale = AppLanguage.locale(localizations: ["ja"], current: Locale(identifier: "ja_JP"))
        #expect(LocalizedText.isJapanese(locale))
        #expect(locale.region == .japan)
    }

    @Test func noLocalizationFallsBackToEnglish() {
        let locale = AppLanguage.locale(localizations: [], current: Locale(identifier: "fr_FR"))
        #expect(locale.language.languageCode == .english)
        #expect(locale.region == .france)
    }
}
