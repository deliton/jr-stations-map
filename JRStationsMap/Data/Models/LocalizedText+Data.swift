import Foundation

extension LocalizedText {
    init(japanese: String, translation: String?) {
        self.init(japanese: japanese, english: translation.flatMap { $0.isEmpty ? nil : $0 } ?? japanese)
    }

    static func either(japanese: String?, english: String?) -> LocalizedText? {
        let japanese = japanese.flatMap { $0.isEmpty ? nil : $0 }
        let english = english.flatMap { $0.isEmpty ? nil : $0 }
        guard let base = japanese ?? english else { return nil }
        return LocalizedText(japanese: base, english: english ?? base)
    }
}
