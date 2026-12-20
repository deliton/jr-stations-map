import Foundation

struct LocalizedText: Hashable {
    let japanese: String
    let english: String

    func resolved(for locale: Locale) -> String {
        Self.isJapanese(locale) ? japanese : english
    }

    func counterpart(for locale: Locale) -> String {
        Self.isJapanese(locale) ? english : japanese
    }

    static func isJapanese(_ locale: Locale) -> Bool {
        locale.language.languageCode == .japanese
    }
}
