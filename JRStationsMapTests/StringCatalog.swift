import Foundation
import Testing

struct StringCatalog: Decodable {
    struct Unit: Decodable {
        let state: String
        let value: String
    }

    struct Variant: Decodable {
        let stringUnit: Unit
    }

    struct Substitution: Decodable {
        let variations: [String: [String: Variant]]
    }

    struct Localization: Decodable {
        let stringUnit: Unit?
        let variations: [String: [String: Variant]]?
        let substitutions: [String: Substitution]?

        var units: [Unit] {
            let varied = (variations ?? [:]).values.flatMap(\.values)
            let substituted = (substitutions ?? [:]).values.flatMap { $0.variations.values.flatMap(\.values) }
            return [stringUnit].compactMap { $0 } + (varied + substituted).map(\.stringUnit)
        }
    }

    struct Entry: Decodable {
        let localizations: [String: Localization]?
    }

    let sourceLanguage: String
    let strings: [String: Entry]

    static func load(_ name: String) throws -> StringCatalog {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "JRStationsMap/Localization/\(name).xcstrings")
        return try JSONDecoder().decode(StringCatalog.self, from: Data(contentsOf: url))
    }
}

enum AppStrings {
    static func bundle(_ language: String) throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    static func format(_ key: String, language: String, _ arguments: any CVarArg...) throws -> String {
        let format = try bundle(language).localizedString(forKey: key, value: nil, table: nil)
        return String(format: format, locale: Locale(identifier: language), arguments: arguments)
    }

    static func searchSummary(query: String, count: Int, locale: String) -> String {
        var resource = LocalizedStringResource("「\(query)」の検索結果 \(count)件")
        resource.locale = Locale(identifier: locale)
        return String(localized: resource)
    }
}
