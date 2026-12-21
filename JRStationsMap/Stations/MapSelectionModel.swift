import Foundation
import Observation

struct MapSelection: Hashable {
    let detail: StationDetail
    let fact: TownFact?
}

@MainActor
@Observable
final class MapSelectionModel {
    private var store: (any StationStore)?
    private(set) var selection: MapSelection?
    private(set) var pinnedID: String?
    private var loads = 0
    var showsArea = false

    init(store: (any StationStore)?) {
        self.store = store
    }

    func attach(_ store: (any StationStore)?) {
        guard self.store == nil else { return }
        self.store = store
    }

    var isPinned: Bool {
        pinnedID != nil
    }

    func select(_ id: String) {
        Task { await pick(id) }
    }

    func settle(_ center: Coordinate) {
        Task { await follow(center) }
    }

    func toggleArea() {
        showsArea.toggle()
    }

    func closeArea() {
        showsArea = false
    }

    func pick(_ id: String) async {
        if pinnedID == id {
            release()
            return
        }
        pinnedID = id
        await load(id)
    }

    func follow(_ center: Coordinate) async {
        guard !isPinned, let store else { return }
        guard let nearest = try? await store.nearestStations(to: center, limit: 1).first, !isPinned else { return }
        if nearest.id != selection?.detail.id {
            await load(nearest.id)
        }
    }

    func release() {
        pinnedID = nil
    }

    private func load(_ id: String) async {
        loads += 1
        let ticket = loads
        guard let store, let detail = try? await store.station(id: id) else { return }
        let history = try? await store.history(stationID: id)
        guard ticket == loads else { return }
        selection = MapSelection(detail: detail, fact: TownFact(town: history?.town))
        if selection?.fact == nil {
            showsArea = false
        }
    }
}
