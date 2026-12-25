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
    let motion: ShinkansenMotion
    var proxy: MapProxy?

    var body: some View {
        let marks = currentMarks
        let _ = DragProbe.log("BODY selected \(selected?.id ?? "none")")
        Map(position: $locator.position) {
            RailLines(lines: model.lines, lit: model.express, weight: model.weight)
            places
            if showsStations {
                PlatformLinks(stations: model.links(keeping: keptIDs), weight: model.weight)
                StationMarkers(marks: marks, nearest: nearest(to:at:), onSelect: onSelect)
            }
            UserMapContent(fix: fix, onTap: selectStation(underPositionAt:))
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .onMapCameraChange(frequency: .onEnd) { context in
            locator.settle()
            DragProbe.start()
            DragProbe.log("SETTLED \(context.camera.centerCoordinate.longitude)")
            locator.hold.letGo()
            model.heading = context.camera.heading
            model.show(context.region, scale: scale)
            motion.widen(to: model.weight.expressStroke.lineWidth)
            motion.show(model.express, detail: LineDetail.fitting(context.region), in: frame(context.camera))
            Task { await motion.catchUp { frame(context.camera) } }
            onSettle(SettledCamera(context))
        }
        .onMapCameraChange(frequency: .continuous) { context in
            let seen = motion.isRunning ? frame(context.camera) : nil
            model.follow(context.region, scale: seen?.scale ?? scale)
            motion.widen(to: model.weight.expressStroke.lineWidth)
            motion.follow(model.express, in: seen ?? frame(context.camera))
            onMove()
            DragProbe.changes += 1
            DragProbe.camera = String(format: "%.5f", context.camera.centerCoordinate.longitude)
        }
        .onGeometryChange(for: CGSize.self) {
            $0.size
        } action: {
            model.size = $0
        }
        .background { MapHoldAnchor(hold: locator.hold) }
        .onChange(of: marks.covers, initial: true) { motion.cover(marks.covers) }
        .overlay { ShinkansenMotionLayer(motion: motion).ignoresSafeArea() }
        .overlay(alignment: .top) { statusLabel }
    }

    func nearest(to station: StationRecord, at offset: CGPoint) -> String? {
        model.station(at: offset, from: station.place, keeping: keptIDs)?.id
    }

    func selectStation(underPositionAt offset: CGPoint) {
        guard showsStations, let place = fix?.coordinate else { return }
        guard let station = model.station(at: offset, from: place, keeping: keptIDs) else { return }
        onSelect(station.id)
    }

    private var currentMarks: MapMarks {
        guard showsStations else {
            return MapMarks(stations: [], selected: nil, tagged: [:], dot: model.weight.dot, places: places.places)
        }
        return model.marks(
            keeping: keptIDs, selected: selected, places: places.places,
            user: fix?.spot
        )
    }

    private func frame(_ camera: MapCamera) -> MapFrame? {
        guard let proxy, camera.pitch < 1 else { return nil }
        return MapFrame(around: motion.middle) { proxy.convert($0, from: .global).map { Coordinate($0) } }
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
        let ends = [middle, side].compactMap { proxy.convert($0, from: .local) }.map { Coordinate($0) }
        guard ends.count == 2 else { return nil }
        return StationDensity.scale(from: ends[0], to: ends[1], apart: StationMapDefaults.ruler)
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
                        .onTapGesture(perform: tap)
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

    func tap(_ point: CGPoint) {
        onTap(CGPoint(x: point.x - Size.icon / 2, y: point.y - Size.icon / 2))
    }
}

struct StationMarkers: MapContent {
    let marks: MapMarks
    let nearest: (StationRecord, CGPoint) -> String?
    let onSelect: (String) -> Void

    var body: some MapContent {
        ForEach(marks.stations) { station in
            Annotation(station.title, coordinate: station.coordinate, anchor: .center) {
                StationMapMarker(
                    station: station, hub: marks.selected?.hub(at: station.id), dot: marks.dot,
                    labelIsAbove: marks.labelIsAbove, tag: marks.tagged[station.id],
                    nearest: nearest, onSelect: onSelect
                )
            }
            .annotationTitles(marks.selected?.id == station.id ? .hidden : .automatic)
        }
    }
}

struct StationMapMarker: View {
    let station: StationRecord
    let hub: SelectedStation?
    var dot = Size.stationDot
    var labelIsAbove = false
    var tag: TagSide?
    var nearest: ((StationRecord, CGPoint) -> String?)?
    let onSelect: (String) -> Void

    private var frame: CGSize {
        hub == nil ? CGSize(width: Size.hit, height: Size.hit) : CGSize(width: Size.hub, height: StationHub.height)
    }

    var body: some View {
        StationPin(hub: hub, labelIsAbove: labelIsAbove, tag: tag) {
            StationDot(color: station.pinColor, diameter: dot)
                .shinkansenStop(station.isShinkansenStop, tag: tag, radius: dot / 2)
        }
        .onTapGesture(perform: tap)
        .accessibilityElement(children: .ignore)
        .contentShape(.accessibility, Ellipse())
        .accessibilityLabel(station.title)
        .accessibilityValue(station.isShinkansenStop ? Text("新幹線停車駅") : Text(verbatim: ""))
        .accessibilityAddTraits(hub != nil ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, select)
        .accessibilityIdentifier("map.station.\(station.id)")
    }

    func tap(_ point: CGPoint) {
        touch(CGPoint(x: point.x - frame.width / 2, y: point.y - frame.height / 2))
    }

    func touch(_ offset: CGPoint) {
        onSelect(nearest?(station, offset) ?? station.id)
    }

    func select() {
        onSelect(station.id)
    }
}
