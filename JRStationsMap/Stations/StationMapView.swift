import MapKit
import SwiftUI

struct StationMapView: View {
    static let marker = RailLine(name: LocalizedText(japanese: "JR", english: "JR"), hex: "1E88FF")
    static let stroke = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)

    let model: StationMapModel
    @Bindable var locator: MapLocator
    let fix: UserFix?
    let selectedID: String?
    let showsStations: Bool
    let places: MapPlacePins
    let onSelect: (String) -> Void
    let onTap: (CGPoint) -> Void
    let onSettle: (MKCoordinateRegion) -> Void
    let onMove: () -> Void

    var body: some View {
        Map(position: $locator.position) {
            ForEach(model.lines) { path in
                MapPolyline(coordinates: path.coordinates)
                    .stroke(path.color, style: Self.stroke)
            }
            places
            if showsStations {
                ForEach(model.stations) { station in
                    Annotation(station.title, coordinate: station.coordinate, anchor: .center) {
                        StationMapMarker(station: station, isSelected: station.id == selectedID, onSelect: onSelect)
                    }
                }
            }
            UserMapContent(fix: fix)
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .gesture(SpatialTapGesture(coordinateSpace: .global).onEnded { onTap($0.location) })
        .onMapCameraChange(frequency: .onEnd) { context in
            model.show(context.region)
            onSettle(context.region)
        }
        .onMapCameraChange(frequency: .continuous) { _ in onMove() }
        .overlay(alignment: .top) {
            Text(String(localized: model.status.text))
                .jrTextStyle(.status)
                .foregroundStyle(Color(.onFloating))
                .padding(.vertical, Space.pt8)
                .padding(.horizontal, Space.pt14)
                .background(Color(.floating), in: Capsule())
                .padding(.top, Space.pt8)
                .accessibilityAddTraits(.updatesFrequently)
                .accessibilityIdentifier("map.status")
        }
    }
}

struct UserMapContent: MapContent {
    let fix: UserFix?

    var body: some MapContent {
        if let fix {
            if fix.isExact {
                Annotation("現在地", coordinate: fix.coordinate.point, anchor: .center) {
                    UserLocationMarker()
                        .frame(width: Size.icon, height: Size.icon)
                        .allowsHitTesting(false)
                        .accessibilityIdentifier("map.user")
                }
                .annotationTitles(.hidden)
            } else {
                MapCircle(center: fix.coordinate.point, radius: fix.accuracyMeters)
                    .foregroundStyle(Color(.accent).opacity(0.15))
                    .stroke(Color(.accent), lineWidth: 1)
            }
        }
    }
}

struct StationMapMarker: View {
    let station: StationRecord
    let isSelected: Bool
    let onSelect: (String) -> Void

    var body: some View {
        StationDot(line: StationMapView.marker)
            .scaleEffect(isSelected ? 1.4 : 1)
            .frame(width: Size.hit, height: Size.hit)
            .contentShape(Circle())
            .animation(.snappy, value: isSelected)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(station.title)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction(.default, select)
            .accessibilityIdentifier("map.station.\(station.id)")
    }

    func select() {
        onSelect(station.id)
    }
}
