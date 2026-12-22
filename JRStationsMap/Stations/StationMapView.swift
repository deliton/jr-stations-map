import MapKit
import SwiftUI

struct StationMapView: View {
    let model: StationMapModel
    @Bindable var locator: MapLocator
    let fix: UserFix?
    let selected: SelectedStation?
    var keptIDs: Set<String> = []
    let showsStations: Bool
    let places: MapPlacePins
    let onSelect: (String) -> Void
    let onSettle: (SettledCamera) -> Void
    let onMove: () -> Void
    var proxy: MapProxy?

    var body: some View {
        Map(position: $locator.position) {
            RailLines(lines: model.lines, weight: model.weight)
            places
            if showsStations {
                PlatformLinks(stations: model.links(keeping: keptIDs), weight: model.weight)
                ForEach(model.pins(keeping: keptIDs)) { station in
                    Annotation(station.title, coordinate: station.coordinate, anchor: .center) {
                        StationMapMarker(
                            station: station, hub: selected?.hub(at: station.id), dot: model.weight.dot,
                            labelIsAbove: model.crowdsLabel(of: selected, keeping: keptIDs),
                            nearest: { model.station(at: $0, from: station.place, keeping: keptIDs)?.id },
                            onSelect: onSelect
                        )
                    }
                    .annotationTitles(selected?.id == station.id ? .hidden : .automatic)
                }
            }
            UserMapContent(fix: fix, onTap: selectStation(underPositionAt:))
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .onMapCameraChange(frequency: .onEnd) { context in
            model.show(context.region, scale: scale)
            onSettle(SettledCamera(region: context.region, rect: context.rect, heading: context.camera.heading))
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

    private func selectStation(underPositionAt offset: CGPoint) {
        guard showsStations, let place = fix?.coordinate else { return }
        guard let station = model.station(at: offset, from: place, keeping: keptIDs) else { return }
        onSelect(station.id)
    }

    private var statusLabel: some View {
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
    let onTap: (CGPoint) -> Void

    var body: some MapContent {
        if let fix {
            if fix.isExact {
                Annotation("現在地", coordinate: fix.coordinate.point, anchor: .center) {
                    UserLocationMarker()
                        .frame(width: Size.icon, height: Size.icon)
                        .contentShape(.interaction, Rectangle())
                        .onTapGesture { onTap(CGPoint(x: $0.x - Size.icon / 2, y: $0.y - Size.icon / 2)) }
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
    let hub: SelectedStation?
    var dot = Size.stationDot
    var labelIsAbove = false
    var nearest: (CGPoint) -> String? = { _ in nil }
    let onSelect: (String) -> Void

    private var frame: CGSize {
        hub == nil ? CGSize(width: Size.hit, height: Size.hit) : CGSize(width: Size.hub, height: StationHub.height)
    }

    var body: some View {
        StationPin(hub: hub, labelIsAbove: labelIsAbove) {
            StationDot(color: station.pinColor, diameter: dot)
        }
        .onTapGesture { touch(CGPoint(x: $0.x - frame.width / 2, y: $0.y - frame.height / 2)) }
        .accessibilityElement(children: .ignore)
        .contentShape(.accessibility, Ellipse())
        .accessibilityLabel(station.title)
        .accessibilityAddTraits(hub != nil ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, select)
        .accessibilityIdentifier("map.station.\(station.id)")
    }

    func touch(_ offset: CGPoint) {
        onSelect(nearest(offset) ?? station.id)
    }

    func select() {
        onSelect(station.id)
    }
}
