import Foundation
import Observation

struct MapSelection: Hashable {
    let detail: StationDetail
    let fact: TownFact?
    var hasPlaces = false
}

@MainActor
@Observable
final class MapSelectionModel {
    let places: MapPlacesModel
    private var store: (any StationStore)?
    private(set) var selection: MapSelection?
    private(set) var pinnedID: String?
    private var arrivedID: String?
    private var loads = 0
    var showsArea = false

    init(store: (any StationStore)?) {
        self.store = store
        places = MapPlacesModel(store: store)
    }

    func attach(_ store: (any StationStore)?) {
        places.attach(store)
        guard self.store == nil else { return }
        self.store = store
    }

    var marked: SelectedStation? {
        selection.map { SelectedStation($0.detail) }
    }

    var isPinned: Bool {
        pinnedID != nil
    }

    func select(_ id: String) {
        places.deselect()
        Task { await pick(id) }
    }

    func settle(_ center: Coordinate, movedByUser: Bool) {
        Task { await follow(center, movedByUser: movedByUser) }
    }

    func togglePlace(_ id: String, project: MapPlacesModel.Projection) {
        places.toggle(id, project: project)
        closeArea()
    }

    func toggleArea() {
        places.deselect()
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

    func arrive(at id: String) async {
        pinnedID = nil
        arrivedID = id
        await load(id)
    }

    func follow(_ center: Coordinate, movedByUser: Bool = true) async {
        if movedByUser {
            arrivedID = nil
        }
        guard isFree, let store else { return }
        guard let nearest = try? await store.nearestStations(to: center, limit: 1).first, isFree else { return }
        if nearest.id != selection?.detail.id {
            await load(nearest.id)
        }
    }

    private var isFree: Bool {
        !isPinned && arrivedID == nil
    }

    func release() {
        pinnedID = nil
    }

    private func load(_ id: String) async {
        loads += 1
        let ticket = loads
        guard let store, let detail = try? await store.station(id: id) else { return }
        let history = try? await store.history(stationID: id)
        let nearby = try? await store.places(near: id)
        guard ticket == loads else { return }
        selection = MapSelection(
            detail: detail, fact: TownFact(town: history?.town), hasPlaces: nearby?.isEmpty == false
        )
        if selection?.fact == nil {
            showsArea = false
        }
    }
}
