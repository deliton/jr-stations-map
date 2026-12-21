import Foundation

enum AppLanguage {
    static func locale(localizations: [String] = Bundle.main.preferredLocalizations, current: Locale = .current)
        -> Locale
    {
        var components = Locale.Components(locale: current)
        components.languageComponents = Locale.Language.Components(identifier: localizations.first ?? "en")
        return Locale(components: components)
    }
}
