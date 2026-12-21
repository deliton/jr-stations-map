import Foundation
import Observation

@MainActor
struct SearchOpener {
    let model: SearchModel
    let recents: RecentSearchStore
    let router: Router

    func open(_ result: SearchResult) {
        guard let route = result.route else { return }
        recents.add(model.text)
        router.open(route)
    }
}

enum SearchState: Equatable {
    case idle
    case searching(String)
    case results(SearchResults)
    case failed(String)
}

@MainActor
@Observable
final class SearchModel {
    static let pause: Duration = .milliseconds(250)

    var text = ""
    var isEditing = false
    private(set) var state: SearchState = .idle
    private(set) var attempt = 0
    private let pause: Duration

    init(pause: Duration = SearchModel.pause) {
        self.pause = pause
    }

    var trigger: String {
        "\(attempt) \(text)"
    }

    func pick(_ recent: String) {
        text = recent
    }

    func retry() {
        attempt += 1
    }

    func run(in store: (any StationStore)?) async {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, let store else {
            state = .idle
            return
        }
        state = .searching(query)
        do {
            try await Task.sleep(for: pause)
            state = .results(try await store.search(query))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(query)
        }
    }
}
