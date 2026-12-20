import Foundation

struct LocalizedText: Hashable {
    let japanese: String
    let english: String

    func resolved(for locale: Locale) -> String {
        Self.isEnglish(locale) ? english : japanese
    }

    func counterpart(for locale: Locale) -> String {
        Self.isEnglish(locale) ? japanese : english
    }

    static func isEnglish(_ locale: Locale) -> Bool {
        locale.language.languageCode == .english
    }
}
