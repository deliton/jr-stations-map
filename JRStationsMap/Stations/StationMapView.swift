import MapKit
import SwiftUI

struct StationMapView: View {
    static let marker = RailLine(name: LocalizedText(japanese: "JR", english: "JR"), color: Color(.lineKyoto))
    static let stroke = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)

    let model: StationMapModel
    var selectedID: String?
    var showsStations = true
    var onSelect: (String) -> Void = { _ in }
    var onSettle: (Coordinate) -> Void = { _ in }
    @State private var position = MapCameraPosition.region(StationMapDefaults.start)

    var body: some View {
        Map(position: $position) {
            ForEach(model.lines) { path in
                MapPolyline(coordinates: path.coordinates)
                    .stroke(path.color, style: Self.stroke)
            }
            if showsStations {
                ForEach(model.stations) { station in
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

struct StationMapMarker: View {
    let station: StationRecord
    let isSelected: Bool
    let onSelect: (String) -> Void

    var body: some View {
        Button {
            onSelect(station.id)
        } label: {
            StationDot(line: StationMapView.marker)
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
}
