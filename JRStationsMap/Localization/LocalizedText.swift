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

    var withoutStation: LocalizedText {
        LocalizedText(
            japanese: Self.trimmed(japanese, suffix: "駅"), english: Self.trimmed(english, suffix: " Station")
        )
    }

    private static func trimmed(_ text: String, suffix: String) -> String {
        text.count > suffix.count && text.hasSuffix(suffix) ? String(text.dropLast(suffix.count)) : text
    }

    static func isJapanese(_ locale: Locale) -> Bool {
        locale.language.languageCode == .japanese
    }
}
