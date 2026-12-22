import MapKit
import SwiftUI

struct StationMapView: View {
    static let stroke = StrokeStyle(lineWidth: LaneSpread.lineWidth, lineCap: .round, lineJoin: .round)

    let model: StationMapModel
    let selectedID: String?
    let keptIDs: Set<String>
    let showsStations: Bool
    let onSelect: (String) -> Void
    let onSettle: (Coordinate) -> Void
    @State private var position: MapCameraPosition

    init(
        model: StationMapModel, selectedID: String? = nil, keptIDs: Set<String> = [], showsStations: Bool = true,
        onSelect: @escaping (String) -> Void, onSettle: @escaping (Coordinate) -> Void
    ) {
        self.model = model
        self.selectedID = selectedID
        self.keptIDs = keptIDs
        self.showsStations = showsStations
        self.onSelect = onSelect
        self.onSettle = onSettle
        _position = State(initialValue: .region(MapProbe.start ?? StationMapDefaults.start))
    }

    var body: some View {
        Map(position: $position) {
            ForEach(model.lines) { path in
                MapPolyline(coordinates: path.coordinates)
                    .stroke(path.color, style: Self.stroke)
            }
            if showsStations {
                PlatformLinks(stations: model.links)
                ForEach(model.pins(keeping: keptIDs)) { station in
                    Annotation(station.title, coordinate: station.coordinate, anchor: .center) {
                        StationMapMarker(station: station, isSelected: station.id == selectedID, onSelect: onSelect)
                    }
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .onMapCameraChange(frequency: .onEnd) { context in
            model.show(context.region)
            onSettle(Coordinate(latitude: context.region.center.latitude, longitude: context.region.center.longitude))
        }
        .onMapCameraChange(frequency: .continuous) { context in
            model.thin(context.region)
        }
        .onGeometryChange(for: Double.self) {
            Double($0.size.width)
        } action: {
            model.width = $0
        }
        .overlay(alignment: .top) {
            Text(String(localized: model.status.text))
                .jrTextStyle(.status)
                .foregroundStyle(Color(.onFloating))
                .padding(.vertical, Space.pt8)
                .padding(.horizontal, Space.pt14)
                .background(Color(.floating), in: Capsule())
                .padding(.top, Space.pt8)
                .accessibilityIdentifier("map.status")
        }
    }
}

struct PlatformLinks: MapContent {
    static let edge = StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
    static let core = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)

    let stations: [StationRecord]

    var body: some MapContent {
        ForEach(stations) { station in
            MapPolyline(coordinates: station.link).stroke(StationDot.interchange, style: Self.edge)
            MapPolyline(coordinates: station.link).stroke(Color(.onColored), style: Self.core)
        }
    }
}

struct StationMapMarker: View {
    let station: StationRecord
    let isSelected: Bool
    let onSelect: (String) -> Void

    var body: some View {
        Button(action: select) {
            StationDot(color: station.pinColor)
                .scaleEffect(isSelected ? 1.4 : 1)
                .frame(width: Size.hit, height: Size.hit)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .animation(.snappy, value: isSelected)
        .accessibilityLabel(station.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("map.station.\(station.id)")
    }

    func select() {
        onSelect(station.id)
    }
}
