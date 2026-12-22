import SwiftUI

struct MapHomeView: View {
    let map: StationMapModel
    let store: (any StationStore)?
    let openStation: (String) -> Void
    @State private var picker: MapSelectionModel
    @State private var showsStations: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        map: StationMapModel, store: (any StationStore)?, picker: MapSelectionModel = MapSelectionModel(store: nil),
        openStation: @escaping (String) -> Void
    ) {
        self.map = map
        self.store = store
        self.openStation = openStation
        _picker = State(initialValue: picker)
        _showsStations = State(initialValue: true)
    }

    var body: some View {
        StationMapView(
            model: map,
            selectedID: picker.pinnedID,
            keptIDs: keptIDs,
            showsStations: showsStations,
            onSelect: picker.select,
            onSettle: picker.settle
        )
        .safeAreaInset(edge: .top) { controls }
        .safeAreaInset(edge: .bottom, spacing: 0) { sheet }
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: picker.selection)
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: picker.showsArea)
        .onAppear { picker.attach(store) }
    }

    private var keptIDs: Set<String> {
        Set([picker.pinnedID, picker.selection?.detail.id].compactMap(\.self))
    }

    private var controls: some View {
        HStack(spacing: Space.pt8) {
            LayerChip(layer: .stations, isOn: $showsStations)
                .accessibilityIdentifier("map.layer.stations")
            Spacer(minLength: 0)
            if let fact = picker.selection?.fact {
                AreaChip(town: fact.town, isOn: picker.showsArea, action: picker.toggleArea)
            }
        }
        .padding(.horizontal, Space.pt16)
        .padding(.top, Space.pt8)
    }

    @ViewBuilder private var sheet: some View {
        if let selection = picker.selection {
            if picker.showsArea, let fact = selection.fact {
                MapAreaSheet(fact: fact, onClose: picker.closeArea)
                    .transition(.rise)
            } else {
                MapStationSheet(selection: selection, onOpen: openStation)
                    .transition(.rise)
            }
        }
    }
}
