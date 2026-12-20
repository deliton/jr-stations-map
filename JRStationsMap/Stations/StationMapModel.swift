import MapKit
import Observation

enum StationMapDefaults {
    static let limit = 300
    static let start = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 34.9858, longitude: 135.7588),
        span: MKCoordinateSpan(latitudeDelta: 0.14, longitudeDelta: 0.14)
    )
}

@MainActor
@Observable
final class StationMapModel {
    private let database: StationDatabase?
    private(set) var stations: [StationRecord] = []
    private(set) var lines: [LinePath] = []
    private var loadedLines: [LineDetail: [LinePath]] = [:]
    private(set) var status: String

    init(database: StationDatabase?) {
        self.database = database
        status = database == nil ? "The station data is missing" : "Loading stations"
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
            status = "Could not read the station data"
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

    static func describe(_ page: StationPage) -> String {
        switch page.total {
        case 0: "No JR stations here"
        case 1: "1 JR station"
        case ...StationMapDefaults.limit: "\(page.total) JR stations"
        default: "Zoom in to see the \(page.total) JR stations here"
        }
    }
}
