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
    private(set) var selectedID: String?
    private(set) var isTapped = false
    private(set) var dismissals = 0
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

    func select(_ id: String) {
        places.deselect()
        Task { await pick(id) }
    }

    func settle(_ center: Coordinate) {
        Task { await start(near: center) }
    }

    func togglePlace(_ id: String, project: MapPlacesModel.Projection) {
        places.toggle(id, project: project)
        closeArea()
    }

    func placeToggle(by project: @escaping MapPlacesModel.Projection) -> (String) -> Void {
        { self.togglePlace($0, project: project) }
    }

    func toggleArea() {
        places.deselect()
        showsArea.toggle()
    }

    func closeArea() {
        guard showsArea else { return }
        showsArea = false
        dismissals += 1
    }

    func deselect() {
        loads += 1
        dismissals += 1
        selection = nil
        selectedID = nil
        isTapped = true
        showsArea = false
    }

    func pick(_ id: String) async {
        isTapped = true
        await load(id)
    }

    func arrive(at id: String) async {
        isTapped = false
        await load(id)
    }

    func start(near center: Coordinate) async {
        guard selectedID == nil, !isTapped, let store else { return }
        guard let nearest = try? await store.nearestStations(to: center, limit: 1).first, selectedID == nil else {
            return
        }
        await load(nearest.id)
    }

    private func load(_ id: String) async {
        selectedID = id
        loads += 1
        let ticket = loads
        guard let store, let detail = try? await store.station(id: id) else {
            if ticket == loads {
                selectedID = selection?.detail.id
            }
            return
        }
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
