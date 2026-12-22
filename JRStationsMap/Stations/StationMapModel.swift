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
    private(set) var status: MapStatus
    @ObservationIgnored var size = StationMapDefaults.size
    @ObservationIgnored private var loadedLines: [LineDetail: [LinePath]] = [:]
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
            let around = area.widened(by: StationMapDefaults.margin)
            stations = Self.spaced(ranked.filter { around.contains($0.place) }, at: shownScale)
            status = Self.describe(
                shown: Self.count(stations, in: area), total: Self.count(ranked, in: area)
            )
            lines = try paths(LineDetail.fitting(region), from: database).filter { $0.meets(area) }
        } catch {
            stations = []
            lines = []
            status = .unreadable
        }
    }

    func thin(_ region: MKCoordinateRegion, scale: Double? = nil) {
        let scale = scale ?? StationDensity.scale(of: region, width: size.width)
        guard scale * StationDensity.step < shownScale else { return }
        shownScale = scale
        stations = Self.spaced(stations, at: scale)
    }

    func pins(keeping kept: Set<String>) -> [StationRecord] {
        let missing = kept.subtracting(stations.map(\.id))
        guard !missing.isEmpty else { return stations }
        let added = ranked.filter { missing.contains($0.id) }
        return stations.filter { kept.contains($0.id) || Self.isClear($0, of: added, at: shownScale) } + added
    }

    static func isClear(_ station: StationRecord, of others: [StationRecord], at scale: Double) -> Bool {
        others.allSatisfy { StationDensity.distance(station.place, $0.place) * scale >= StationDensity.spacing }
    }

    static func spaced(_ stations: [StationRecord], at scale: Double) -> [StationRecord] {
        stations.filter { $0.clearance * scale >= StationDensity.spacing }
    }

    static func count(_ stations: [StationRecord], in area: StationArea) -> Int {
        stations.filter { area.contains($0.place) }.count
    }

    func paths(_ detail: LineDetail, from database: StationDatabase) throws -> [LinePath] {
        if let loaded = loadedLines[detail] {
            return loaded
        }
        let loaded = try database.linePaths(detail)
        loadedLines[detail] = loaded
        return loaded
    }

    static func describe(shown: Int, total: Int) -> MapStatus {
        guard total > 0 else { return .empty }
        return shown == total ? .stations(total) : .part(shown, total: total)
    }
}
