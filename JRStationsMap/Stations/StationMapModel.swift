import MapKit
import Observation

enum StationMapDefaults {
    static let limitForPlaces = 300
    static let margin = 0.2
    static let size = CGSize(width: 393, height: 759)
    static let ruler: Double = 100
    static let start = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 34.9858, longitude: 135.7588),
        span: MKCoordinateSpan(latitudeDelta: 0.14, longitudeDelta: 0.14)
    )
}

enum MapStatus: Equatable {
    case missing
    case loading
    case unreadable
    case empty
    case stations(Int)
    case part(Int, total: Int)

    var showsPlaces: Bool {
        switch self {
        case .empty, .stations: true
        case .part(_, let total): total <= StationMapDefaults.limitForPlaces
        case .missing, .loading, .unreadable: false
        }
    }

    var text: String.LocalizationValue {
        switch self {
        case .missing: "駅のデータがありません"
        case .loading: "駅を読み込んでいます"
        case .unreadable: "駅のデータを読み込めませんでした"
        case .empty: "この範囲にJRの駅はありません"
        case .stations(let total): "JRの駅 \(total)件"
        case .part(let shown, let total): "JRの駅 \(total)件中\(shown)件"
        }
    }
}

@MainActor
@Observable
final class StationMapModel {
    private let database: StationDatabase?
    private(set) var stations: [StationRecord] = []
    private(set) var lines: [LinePath] = []
    private(set) var express: [ExpressPath] = []
    private(set) var showsLinks = false
    private(set) var weight = LineWeight(line: LineWeight.opening.line)
    private(set) var status: MapStatus
    var heading = 0.0
    @ObservationIgnored var size = StationMapDefaults.size
    @ObservationIgnored private var tracks: [String: LinePath] = [:]
    @ObservationIgnored private var spreadTracks: [String: LinePath] = [:]
    @ObservationIgnored private var spread = LaneSpread(spacing: 0)
    @ObservationIgnored private var laned: [LinePath] = []
    @ObservationIgnored private var ranked: [StationRecord] = []
    @ObservationIgnored private var shownScale = 0.0

    init(database: StationDatabase?) {
        self.database = database
        status = database == nil ? .missing : .loading
    }

    static func bundled() -> StationMapModel {
        StationMapModel(database: try? StationDatabase.bundled())
    }

    func show(_ region: MKCoordinateRegion, scale: Double? = nil) {
        guard let database else { return }
        let area = StationArea(region: region)
        do {
            if ranked.isEmpty {
                ranked = try database.stations()
            }
            shownScale = scale ?? StationDensity.scale(of: region, width: size.width)
            weigh(region)
            let around = area.widened(by: StationMapDefaults.margin)
            stations = Self.spaced(ranked.filter { around.contains($0.place) }, at: shownScale)
            status = Self.describe(
                shown: Self.count(stations, in: area), total: Self.count(ranked, in: area)
            )
            draw(try paths(region, around: around, from: database))
            showsLinks = LineDetail.fitting(region) == .near
        } catch {
            stations = []
            draw([])
            laned = []
            showsLinks = false
            status = .unreadable
        }
    }

    func follow(_ region: MKCoordinateRegion, scale: Double? = nil) {
        let scale = scale ?? StationDensity.scale(of: region, width: size.width)
        thin(region, scale: scale)
        if showsLinks, LineDetail.fitting(region) != .near {
            showsLinks = false
        }
        if respread(region, scale: scale) {
            draw(laned.map(sideBySide))
        }
    }

    private func draw(_ paths: [LinePath]) {
        lines = paths
        express = ExpressPath.unshared(paths)
    }

    func thin(_ region: MKCoordinateRegion, scale: Double? = nil) {
        let scale = scale ?? StationDensity.scale(of: region, width: size.width)
        guard scale * StationDensity.step < shownScale else { return }
        shownScale = scale
        weigh(region)
        stations = Self.spaced(stations, at: scale)
    }

    private func weigh(_ region: MKCoordinateRegion) {
        let fitting = LineWeight(scale: shownScale, latitude: region.center.latitude)
        if fitting != weight {
            weight = fitting
        }
    }

    func pins(keeping kept: Set<String>) -> [StationRecord] {
        let missing = kept.subtracting(stations.map(\.id))
        guard !missing.isEmpty else { return stations }
        let added = ranked.filter { missing.contains($0.id) }
        return stations.filter { kept.contains($0.id) || Self.isClear($0, of: added, at: shownScale) } + added
    }

    func marks(
        keeping kept: Set<String>, selected: SelectedStation?, places: [MapPlaceRecord] = [], user: Coordinate? = nil
    ) -> MapMarks {
        let shown = pins(keeping: kept)
        let layout = TagLayout(
            scale: shownScale, heading: heading, hubID: selected?.id, dot: weight.dot,
            places: places.map(\.coordinate)
        )
        return MapMarks(
            stations: shown, selected: selected,
            tagged: layout.sides(of: tagged(shown, selectedID: selected?.id)), dot: weight.dot,
            labelIsAbove: crowdsLabel(of: selected, keeping: kept, user: user), places: places, user: user
        )
    }

    private func tagged(_ pins: [StationRecord], selectedID: String?) -> [StationRecord] {
        let stops = pins.filter(\.isShinkansenStop)
        let chosen = stops.filter { $0.id == selectedID }
        let others = stops.filter { station in
            station.tagClearance * shownScale >= StationDensity.tagSpacing
                && Self.isClear(station, of: chosen, at: shownScale, by: StationDensity.tagSpacing)
        }
        return chosen + others
    }

    static func isClear(
        _ station: StationRecord, of others: [StationRecord], at scale: Double,
        by spacing: Double = StationDensity.spacing
    ) -> Bool {
        others.allSatisfy { StationDensity.distance(station.place, $0.place) * scale >= spacing }
    }

    func crowdsLabel(of hub: SelectedStation?, keeping kept: Set<String>, user: Coordinate? = nil) -> Bool {
        guard let hub else { return false }
        let middle = StationDensity.position(hub.coordinate)
        let label = StationHub.labelBox(width: StationHubLabel.width(of: hub.name), above: false)
        let covers = { (place: Coordinate, reach: CGFloat) in
            let offset = self.screenOffset(to: place, from: middle)
            return label.insetBy(dx: -reach, dy: -reach).contains(CGPoint(x: offset.x, y: offset.y))
        }
        return user.map { covers($0, MapMarks.userRadius) } == true
            || pins(keeping: kept).contains { $0.id != hub.id && covers($0.place, weight.dot / 2 - 2) }
    }

    func station(at offset: CGPoint, from place: Coordinate, keeping kept: Set<String>) -> StationRecord? {
        let middle = StationDensity.position(place)
        let touch = SIMD2<Double>(offset.x, offset.y)
        let found = pins(keeping: kept).map { station in
            (station: station, away: screenOffset(to: station.place, from: middle) - touch)
        }
        let touched = found.filter { max(abs($0.away.x), abs($0.away.y)) <= Size.hit / 2 }
        return touched.min { hypot($0.away.x, $0.away.y) < hypot($1.away.x, $1.away.y) }?.station
    }

    private func screenOffset(to place: Coordinate, from middle: SIMD2<Double>) -> SIMD2<Double> {
        StationDensity.turned((StationDensity.position(place) - middle) * shownScale, by: heading)
    }

    func links(keeping kept: Set<String>) -> [StationRecord] {
        showsLinks ? pins(keeping: kept).filter { !$0.link.isEmpty } : []
    }

    static func spaced(_ stations: [StationRecord], at scale: Double) -> [StationRecord] {
        stations.filter { $0.clearance * scale >= StationDensity.spacing }
    }

    static func count(_ stations: [StationRecord], in area: StationArea) -> Int {
        stations.filter { area.contains($0.place) }.count
    }

    func paths(
        _ region: MKCoordinateRegion, around area: StationArea, from database: StationDatabase
    ) throws -> [LinePath] {
        let detail = LineDetail.fitting(region)
        let found = try database.linePaths(detail, in: area, known: tracks)
        tracks.merge(found.map { ($0.id, $0) }) { known, _ in known }
        laned = detail == .near ? found : []
        guard detail == .near else { return found }
        _ = respread(region, scale: shownScale)
        return laned.map(sideBySide)
    }

    private func respread(_ region: MKCoordinateRegion, scale: Double) -> Bool {
        let fitting = spread.following(scale: scale, latitude: region.center.latitude)
        guard !laned.isEmpty, fitting != spread else { return false }
        spread = fitting
        spreadTracks = [:]
        return true
    }

    private func sideBySide(_ track: LinePath) -> LinePath {
        if let known = spreadTracks[track.id] {
            return known
        }
        let moved = track.spread(spread)
        spreadTracks[track.id] = moved
        return moved
    }

    static func describe(shown: Int, total: Int) -> MapStatus {
        guard total > 0 else { return .empty }
        return shown == total ? .stations(total) : .part(shown, total: total)
    }
}
