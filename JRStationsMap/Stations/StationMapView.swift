import MapKit
import SwiftUI

struct StationMapView: View {
    static let marker = RailLine(name: LocalizedText(japanese: "JR", english: "JR"), color: Color(.lineKyoto))
    static let stroke = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)

    let model: StationMapModel
    @Bindable var locator: MapLocator
    let fix: UserFix?
    let selected: SelectedStation?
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
                        StationMapMarker(station: station, hub: selected?.hub(at: station.id), onSelect: onSelect)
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
        .simultaneousGesture(DragGesture().onChanged { _ in locator.moveByHand() })
        .simultaneousGesture(MagnifyGesture().onChanged { _ in locator.moveByHand() })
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
    let hub: [RailLine]?
    let onSelect: (String) -> Void

    var body: some View {
        StationPin(hub: hub) { StationDot(line: StationMapView.marker) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(station.title)
            .accessibilityAddTraits(hub != nil ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction(.default, select)
            .accessibilityIdentifier("map.station.\(station.id)")
    }

    func select() {
        onSelect(station.id)
    }
}
