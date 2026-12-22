import CoreGraphics
import Observation

@MainActor
@Observable
final class MapPlacesModel {
    typealias Projection = (Coordinate) -> CGPoint?

    nonisolated static let candidates = 120

    private var store: (any StationStore)?
    private var area: StationArea?
    private var found: [PinLayer: [MapPlaceRecord]] = [:]
    private var requests = 0
    private(set) var loads = 0
    private(set) var pins: [MapPlaceRecord] = []
    private(set) var selected: MapPlaceRecord?
    private(set) var calloutTip: CGPoint?
    var showsHistory = true
    var showsSights = true

    init(store: (any StationStore)?) {
        self.store = store
    }

    func attach(_ store: (any StationStore)?) {
        guard self.store == nil else { return }
        self.store = store
    }

    var layers: Set<PinLayer> {
        Set([showsHistory ? .history : nil, showsSights ? .sights : nil].compactMap { $0 })
    }

    func load(_ area: StationArea?) async {
        requests += 1
        let request = requests
        let places = await fetch(area)
        guard request == requests else { return }
        self.area = area
        found = places
        loads += 1
    }

    func arrange(
        around stations: [Coordinate], hub: Coordinate? = nil, labelIsAbove: Bool = false,
        space: HubSpace = HubSpace(), project: Projection
    ) {
        let layout = MapPinLayout(
            stations: stations.compactMap(project), hub: hub.flatMap(project), labelIsAbove: labelIsAbove,
            raisedLabel: space.raisedLabel?.placed(project),
            tagSides: space.tagSides.compactMap { $0.placed(project) }
        )
        pins = layout.fitting(ranked, project: project)
        if let selected, !pins.contains(selected) {
            deselect()
        }
        follow(project)
    }

    func follow(_ project: Projection) {
        guard let selected else { return }
        calloutTip = project(selected.coordinate)
    }

    func toggle(_ id: String, project: Projection) {
        selected = selected?.id == id ? nil : pins.first { $0.id == id }
        calloutTip = selected.flatMap { project($0.coordinate) }
    }

    func deselect() {
        selected = nil
        calloutTip = nil
    }

    private var ranked: [MapPlaceRecord] {
        let history = showsHistory ? found[.history] ?? [] : []
        let sights = showsSights ? found[.sights] ?? [] : []
        let others = MapPinLayout.alternating(history, sights)
        guard let selected, layers.contains(selected.kind.layer), area?.contains(selected.coordinate) == true else {
            return others
        }
        return [selected] + others.filter { $0.id != selected.id }
    }

    private func fetch(_ area: StationArea?) async -> [PinLayer: [MapPlaceRecord]] {
        guard let area, let store else { return [:] }
        let history = try? await store.mapPlaces(.history, in: area, limit: Self.candidates)
        let sights = try? await store.mapPlaces(.sights, in: area, limit: Self.candidates)
        return [.history: history ?? [], .sights: sights ?? []]
    }
}
