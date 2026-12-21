import Foundation
import Testing

@testable import JRStationsMap

@MainActor
struct SearchModelTests {
    @Test func emptyTextIsIdle() async throws {
        let model = SearchModel(pause: .zero)
        model.text = "  "
        await model.run(in: try StationLibrary.bundled())
        #expect(model.state == .idle)
    }

    @Test func withoutDataTheSearchStaysIdle() async {
        let model = SearchModel(pause: .zero)
        model.text = "kyoto"
        await model.run(in: nil)
        #expect(model.state == .idle)
    }

    @Test func textFindsResults() async throws {
        let model = SearchModel(pause: .zero)
        model.text = " kyoto "
        await model.run(in: try StationLibrary.bundled())
        guard case .results(let results) = model.state else {
            Issue.record("no results: \(model.state)")
            return
        }
        #expect(results.query == "kyoto")
        #expect(results.stations.first?.id == "Q801046")
    }

    @Test func aBrokenStoreFailsAndCanRetry() async {
        let model = SearchModel(pause: .zero)
        model.text = "kyoto"
        let before = model.trigger
        await model.run(in: FailingStore())
        #expect(model.state == .failed("kyoto"))
        model.retry()
        #expect(model.trigger != before)
    }

    @Test func aCancelledSearchKeepsWaiting() async throws {
        let model = SearchModel(pause: .seconds(30))
        model.text = "kyoto"
        let store = try StationLibrary.bundled()
        let task = Task { await model.run(in: store) }
        try await Task.sleep(for: .milliseconds(100))
        task.cancel()
        await task.value
        #expect(model.state == .searching("kyoto"))
    }
}

@MainActor
struct RecentSearchStoreTests {
    @Test func newestFirstWithoutRepeatsAndCapped() {
        let defaults = Fresh.defaults()
        let store = RecentSearchStore(defaults: defaults)
        for text in ["a", "b", "Kyōto", "c", "d", "e", "kyoto ", "  "] {
            store.add(text)
        }
        #expect(store.items == ["kyoto", "e", "d", "c", "b"])
        #expect(RecentSearchStore(defaults: defaults).items == store.items)
    }
}

struct LoadableTests {
    @Test func loadingResultsBecomeStates() async {
        #expect(await Loadable.from { 1 } == .loaded(1))
        #expect(await Loadable<Int>.from { nil } == .missing)
        #expect(await Loadable<Int>.from { throw StationDatabaseError.query("x") } == .failed)
        #expect(Loadable.loaded(2).value == 2)
        #expect(Loadable<Int>.loading.value == nil)
    }
}
