import Foundation
import Observation

@MainActor
@Observable
final class Router {
    var path: [Route]
    var isSearching = false

    init(path: [Route] = []) {
        self.path = path
    }

    func open(_ route: Route) {
        isSearching = false
        guard path.last != route else { return }
        path.append(route)
    }

    func back() {
        _ = path.popLast()
    }

    func home() {
        isSearching = false
        path.removeAll()
    }

    func search() {
        isSearching = true
    }

    func closeSearch() {
        isSearching = false
    }
}
