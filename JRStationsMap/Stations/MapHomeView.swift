import MapKit
import SwiftUI

struct MapHomeView: View {
    let map: StationMapModel
    let store: (any StationStore)?
    let location: LocationModel?
    let openStation: (String) -> Void
    @State private var picker: MapSelectionModel
    @State private var locator: MapLocator
    @State private var showsStations: Bool
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        map: StationMapModel, store: (any StationStore)?, location: LocationModel? = nil,
        picker: MapSelectionModel = MapSelectionModel(store: nil), openStation: @escaping (String) -> Void
    ) {
        self.map = map
        self.store = store
        self.location = location
        self.openStation = openStation
        _picker = State(initialValue: picker)
        _locator = State(initialValue: MapLocator())
        _showsStations = State(initialValue: true)
    }

    var body: some View {
        MapReader { proxy in
            StationMapView(
                model: map,
                locator: locator,
                fix: location?.fix,
                selectedID: picker.selectedID,
                showsStations: showsStations,
                onSelect: picker.select,
                onTap: { tap in choose(at: tap) { proxy.convert($0.point, to: .global) } },
                onSettle: picker.settle
            )
        }
        .overlay(alignment: .bottomTrailing) { locateButton }
        .safeAreaInset(edge: .top) { controls }
        .safeAreaInset(edge: .bottom, spacing: 0) { sheet }
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: picker.selection)
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: picker.showsArea)
        .modifier(LocationAlert(notice: $locator.notice, openURL: openURL))
        .onAppear(perform: appear)
        .onDisappear(perform: disappear)
        .onChange(of: location?.failures, locator.fail)
        .task(id: location?.fix) { await locator.update(location?.fix, store: store, picker: picker) }
    }

    func appear() {
        picker.attach(store)
        location?.start()
    }

    func disappear() {
        location?.stop()
    }

    func choose(at tap: CGPoint, project: (Coordinate) -> CGPoint?) {
        guard showsStations, let id = map.station(at: tap, project: project) else { return }
        picker.select(id)
    }

    func locate() {
        guard let location else { return }
        let animation = Motion.respecting(reduceMotion, Motion.screen)
        Task { await locator.locate(location, store: store, picker: picker, animation: animation) }
    }

    @ViewBuilder private var locateButton: some View {
        if let location {
            JRIconButton(
                icon: .navigate, label: location.access == .allowed ? "現在地に戻る" : "現在地を使う", kind: .fab,
                action: locate
            )
            .padding(Space.pt16)
            .accessibilityIdentifier("map.locate")
        }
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
                MapStationSheet(selection: selection, nearest: locator.nearest, onOpen: openStation)
                    .transition(.rise)
            }
        }
    }
}
