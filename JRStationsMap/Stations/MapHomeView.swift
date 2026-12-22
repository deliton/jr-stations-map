import MapKit
import SwiftUI

struct MapHomeView: View {
    let map: StationMapModel
    let store: (any StationStore)?
    let location: LocationModel?
    let open: (Route) -> Void
    @State private var picker: MapSelectionModel
    @State private var locator: MapLocator
    @State private var motion: ShinkansenMotion
    @State private var showsStations: Bool
    @State private var camera: SettledCamera?
    @State private var size = CGSize.zero
    @State private var height: CGFloat = 0
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        map: StationMapModel, store: (any StationStore)?, location: LocationModel? = nil,
        picker: MapSelectionModel = MapSelectionModel(store: nil), open: @escaping (Route) -> Void
    ) {
        self.map = map
        self.store = store
        self.location = location
        self.open = open
        _picker = State(initialValue: picker)
        _locator = State(initialValue: MapLocator())
        _motion = State(initialValue: ShinkansenMotion())
        _showsStations = State(initialValue: true)
    }

    var body: some View {
        MapReader { proxy in
            stationMap(proxy)
                .overlay { MapCalloutLayer(places: places, onOpen: openPlace).ignoresSafeArea(edges: .bottom) }
                .onGeometryChange(for: CGSize.self) {
                    Self.fullSize($0)
                } action: {
                    size = $0
                }
        }
        .onChange(of: size, arrange)
        .onChange(of: places.layers, arrange)
        .onChange(of: showsStations, arrange)
        .onChange(of: picker.marked, arrange)
        .safeAreaInset(edge: .top) { controls }
        .safeAreaInset(edge: .bottom, spacing: 0) { StationSheetReserve() }
        .overlay(alignment: .bottom) { panel }
        .onGeometryChange(for: CGFloat.self) {
            $0.size.height + $0.safeAreaInsets.top
        } action: {
            height = $0
        }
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

    static func projection(_ proxy: MapProxy) -> MapPlacesModel.Projection {
        { proxy.convert($0.point, to: .global) }
    }

    func openPlace(_ id: String) {
        open(.place(id))
    }

    private var places: MapPlacesModel { picker.places }

    nonisolated static func fullSize(_ map: GeometryProxy) -> CGSize {
        let hidden = map.safeAreaInsets
        return CGSize(
            width: map.size.width + hidden.leading + hidden.trailing,
            height: map.size.height + hidden.top + hidden.bottom
        )
    }

    func loadPlaces(in region: MKCoordinateRegion) async {
        await places.load(map.status.showsPlaces ? StationArea(region: region) : nil)
        arrange()
    }

    func arrange() {
        guard let camera, let flat = FlatMap(camera, size: size) else { return }
        let marks = map.marks(keeping: keptIDs, selected: picker.marked)
        places.arrange(
            around: stationPoints, hub: hub, labelIsAbove: marks.labelIsAbove,
            space: showsStations ? marks.hubSpace : HubSpace(),
            project: flat.place
        )
    }

    private var stationPoints: [Coordinate] {
        showsStations ? map.pins(keeping: keptIDs).map { Coordinate($0.coordinate) } : []
    }

    private var hub: Coordinate? {
        showsStations ? picker.marked?.coordinate : nil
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

    private var keptIDs: Set<String> {
        Set([picker.selectedID, picker.selection?.detail.id].compactMap(\.self))
    }

    private var controls: some View {
        MapControls(
            showsStations: $showsStations, places: places, town: picker.selection?.fact?.town,
            showsArea: picker.showsArea, onArea: picker.toggleArea
        )
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: picker.showsArea)
    }

    private var panel: some View {
        VStack(spacing: 0) {
            locateButton
                .frame(maxWidth: .infinity, alignment: .trailing)
            sheet
        }
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: picker.selection)
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: picker.showsArea)
    }

    private var leave: AnyTransition { reduceMotion ? .opacity : .rise }

    private func stationSheet(_ selection: MapSelection) -> some View {
        let sheet = MapStationSheet(
            selection: selection,
            isNearest: selection.detail.id == locator.nearestID,
            trip: StationTrip(from: location?.fix, to: selection.detail.summary.coordinate),
            onOpen: open,
            onDeselect: picker.deselect
        )
        return sheet.modifier(PullableSheet(full: height, onOpen: sheet.open, onClose: picker.deselect))
    }

    private func stationMap(_ proxy: MapProxy) -> some View {
        let project = Self.projection(proxy)
        return StationMapView(
            model: map,
            locator: locator,
            fix: location?.fix,
            selected: picker.marked,
            keptIDs: keptIDs,
            showsStations: showsStations,
            places: MapPlacePins(places: places.pins, selectedID: places.selected?.id) { id in
                picker.togglePlace(id, project: project)
            },
            onSelect: picker.select,
            onSettle: { settled in
                camera = settled
                picker.settle(Coordinate(settled.region.center))
                Task { await loadPlaces(in: settled.region) }
            },
            onMove: { places.follow(project) },
            motion: motion,
            proxy: proxy
        )
    }

    @ViewBuilder private var sheet: some View {
        if let selection = picker.selection {
            if picker.showsArea, let fact = selection.fact {
                MapAreaSheet(fact: fact, onClose: picker.closeArea)
                    .modifier(PullableSheet(full: height, onClose: picker.closeArea))
                    .id(picker.dismissals)
                    .transition(leave)
            } else {
                stationSheet(selection)
                    .id(picker.dismissals)
                    .transition(leave)
            }
        }
    }
}
