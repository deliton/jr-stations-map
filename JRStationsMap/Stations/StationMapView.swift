import MapKit
import SwiftUI

struct StationMapView: View {
    static let marker = RailLine(name: LocalizedText(japanese: "JR", english: "JR"), color: Color(.lineKyoto))
    static let stroke = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)

    @State private var model: StationMapModel
    @State private var position = MapCameraPosition.region(StationMapDefaults.start)

    init(model: StationMapModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        Map(position: $position) {
            ForEach(model.lines) { path in
                MapPolyline(coordinates: path.coordinates)
                    .stroke(path.color, style: Self.stroke)
            }
            ForEach(model.stations) { station in
                Annotation(station.title, coordinate: station.coordinate, anchor: .center) {
                    StationDot(line: Self.marker)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(station.title)
                        .accessibilityIdentifier("map.station.\(station.id)")
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .onMapCameraChange(frequency: .onEnd) { context in
            model.show(context.region)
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
