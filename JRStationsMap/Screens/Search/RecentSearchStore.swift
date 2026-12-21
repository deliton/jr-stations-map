import Foundation
import Observation

@MainActor
@Observable
final class RecentSearchStore {
    nonisolated static let key = "search.recent"
    nonisolated static let limit = 5

    private let defaults: UserDefaults
    private(set) var items: [String]

    init(defaults: UserDefaults) {
        self.defaults = defaults
        items = defaults.stringArray(forKey: Self.key) ?? []
    }

    func add(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.removeAll { $0.compare(trimmed, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
        items.insert(trimmed, at: 0)
        items = Array(items.prefix(Self.limit))
        defaults.set(items, forKey: Self.key)
    }
}
