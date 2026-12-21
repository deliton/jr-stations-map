import SwiftUI

struct MapHomeView: View {
    let map: StationMapModel
    let store: (any StationStore)?
    let openStation: (String) -> Void
    @State private var picker = MapSelectionModel(store: nil)
    @State private var showsStations = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        StationMapView(
            model: map,
            selectedID: picker.isPinned ? picker.selection?.detail.id : nil,
            showsStations: showsStations,
            onSelect: { id in Task { await picker.pick(id) } },
            onSettle: { center in Task { await picker.follow(center) } }
        )
        .safeAreaInset(edge: .top) { controls }
        .safeAreaInset(edge: .bottom, spacing: 0) { sheet }
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: picker.selection)
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: picker.showsArea)
        .onAppear { picker.attach(store) }
    }

    private var controls: some View {
        HStack(spacing: Space.pt8) {
            LayerChip(layer: .stations, isOn: $showsStations)
                .accessibilityIdentifier("map.layer.stations")
            Spacer(minLength: 0)
            if let selection = picker.selection, let fact = selection.fact {
                AreaChip(town: fact.town, isOn: picker.showsArea) { picker.showsArea.toggle() }
            }
        }
        .padding(.horizontal, Space.pt16)
        .padding(.top, Space.pt8)
    }

    @ViewBuilder private var sheet: some View {
        if let selection = picker.selection {
            if picker.showsArea, let fact = selection.fact {
                MapAreaSheet(fact: fact, onClose: { picker.showsArea = false })
                    .transition(.rise)
            } else {
                MapStationSheet(selection: selection, onOpen: { openStation(selection.detail.id) })
                    .transition(.rise)
            }
        }
    }
}
