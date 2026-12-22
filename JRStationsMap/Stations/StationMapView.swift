import MapKit
import SwiftUI

struct StationMapView: View {
    static let stroke = StrokeStyle(lineWidth: LaneSpread.lineWidth, lineCap: .round, lineJoin: .round)

    let model: StationMapModel
    @Bindable var locator: MapLocator
    let fix: UserFix?
    let selected: SelectedStation?
    var keptIDs: Set<String> = []
    let showsStations: Bool
    let places: MapPlacePins
    let onSelect: (String) -> Void
    let onTap: (CGPoint) -> Void
    let onSettle: (MKCoordinateRegion) -> Void
    let onMove: () -> Void
    var proxy: MapProxy?

    var body: some View {
        Map(position: $locator.position) {
            ForEach(model.lines) { path in
                MapPolyline(coordinates: path.coordinates)
                    .stroke(path.color, style: Self.stroke)
            }
            places
            if showsStations {
                PlatformLinks(stations: model.links(keeping: keptIDs))
                ForEach(model.pins(keeping: keptIDs)) { station in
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
            model.show(context.region, scale: scale)
            onSettle(context.region)
        }
        .onMapCameraChange(frequency: .continuous) { context in
            model.follow(context.region, scale: scale)
            onMove()
        }
        .onGeometryChange(for: CGSize.self) {
            $0.size
        } action: {
            model.size = $0
        }
        .overlay(alignment: .top) { statusLabel }
    }

    private var statusLabel: some View {
        Text(String(localized: model.status.text))
            .jrTextStyle(.status)
            .foregroundStyle(Color(.onFloating))
            .padding(.vertical, Space.pt8)
            .padding(.horizontal, Space.pt14)
            .background(Color(.floating), in: Capsule())
            .padding(.top, Space.pt8)
            .accessibilityIdentifier("map.status")
    }

    private var scale: Double? {
        guard let proxy else { return nil }
        let middle = CGPoint(x: model.size.width / 2, y: model.size.height / 2)
        let side = CGPoint(x: middle.x + StationMapDefaults.ruler, y: middle.y)
        guard let start = proxy.convert(middle, from: .local), let end = proxy.convert(side, from: .local) else {
            return nil
        }
        return StationDensity.scale(
            from: Coordinate(start), to: Coordinate(end), apart: StationMapDefaults.ruler
        )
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
    let hub: [RailLine]?
    let onSelect: (String) -> Void

    var body: some View {
        StationPin(hub: hub) { StationDot(color: station.pinColor) }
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
