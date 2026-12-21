import Foundation

enum AppLanguage {
    static func locale(localizations: [String] = Bundle.main.preferredLocalizations, current: Locale = .current)
        -> Locale
    {
        var components = Locale.Components(locale: current)
        var language = Locale.Language.Components(identifier: localizations.first ?? "en")
        language.region = current.region
        components.languageComponents = language
        return Locale(components: components)
    }
}
