import MapKit
import Observation

enum StationMapDefaults {
    static let limit = 300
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
    case tooMany(Int)

    var text: String.LocalizationValue {
        switch self {
        case .missing: "駅のデータがありません"
        case .loading: "駅を読み込んでいます"
        case .unreadable: "駅のデータを読み込めませんでした"
        case .empty: "この範囲にJRの駅はありません"
        case .stations(let total): "JRの駅 \(total)件"
        case .tooMany(let total): "拡大するとこの範囲のJRの駅\(total)件を表示します"
        }
    }
}

@MainActor
@Observable
final class StationMapModel {
    private let database: StationDatabase?
    private(set) var stations: [StationRecord] = []
    private(set) var lines: [LinePath] = []
    private var loadedLines: [LineDetail: [LinePath]] = [:]
    private(set) var status: MapStatus

    init(database: StationDatabase?) {
        self.database = database
        status = database == nil ? .missing : .loading
    }

    static func bundled() -> StationMapModel {
        StationMapModel(database: try? StationDatabase.bundled())
    }

    func show(_ region: MKCoordinateRegion) {
        guard let database else { return }
        let area = StationArea(region: region)
        do {
            let page = try database.stations(in: area, limit: StationMapDefaults.limit)
            stations = page.stations
            status = Self.describe(page)
            lines = try paths(LineDetail.fitting(region), from: database).filter { $0.meets(area) }
        } catch {
            stations = []
            lines = []
            status = .unreadable
        }
    }

    func paths(_ detail: LineDetail, from database: StationDatabase) throws -> [LinePath] {
        if let loaded = loadedLines[detail] {
            return loaded
        }
        let loaded = try database.linePaths(detail)
        loadedLines[detail] = loaded
        return loaded
    }

    func station(at tap: CGPoint, project: (Coordinate) -> CGPoint?) -> String? {
        let reached = stations.compactMap { station -> (id: String, distance: CGFloat)? in
            guard let point = project(Coordinate(station.coordinate)) else { return nil }
            let distance = hypot(point.x - tap.x, point.y - tap.y)
            return distance <= Size.hit / 2 ? (station.id, distance) : nil
        }
        return reached.min { $0.distance < $1.distance }?.id
    }

    static func describe(_ page: StationPage) -> MapStatus {
        switch page.total {
        case 0: .empty
        case ...StationMapDefaults.limit: .stations(page.total)
        default: .tooMany(page.total)
        }
    }
}
