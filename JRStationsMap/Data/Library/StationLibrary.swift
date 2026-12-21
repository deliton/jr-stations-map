import Foundation

enum LibraryKey: Hashable {
    case dataset
    case station(String)
    case history(String)
    case places(String)
    case place(String)
    case line(String)
    case lines
    case placeColumns
    case search(String)
    case nearest(Coordinate, Int)
}

actor StationLibrary: StationStore {
    static let cacheCapacity = 64
    static let searchLimit = 20

    let database: SQLiteConnection
    private var cache = LRUCache<LibraryKey, any Sendable>(capacity: StationLibrary.cacheCapacity)

    init(url: URL) throws {
        database = try SQLiteConnection(url: url)
    }

    static func bundled(in bundle: Bundle = .main) throws -> StationLibrary {
        try StationLibrary(url: StationDatabase.bundledURL(in: bundle))
    }

    var cachedCount: Int {
        cache.count
    }

    func cached<Value: Sendable>(_ key: LibraryKey, _ load: () throws -> Value) throws -> Value {
        if let hit = cache.value(for: key), let value = hit as? Value {
            return value
        }
        let value = try load()
        cache.insert(value, for: key)
        return value
    }

    func dataset() throws -> DatasetInfo {
        try cached(.dataset) {
            var meta: [String: String] = [:]
            for (key, value) in try database.rows(
                "SELECT key, value FROM dataset_meta", row: { ($0.text(0), $0.text(1)) })
            {
                meta[key] = value
            }
            return DatasetInfo(
                schemaVersion: try database.userVersion,
                fetchedOn: meta["fetched_on"],
                attribution: meta["attribution"],
                stationCount: try count("SELECT COUNT(*) FROM station WHERE status = 'open' AND parent_id IS NULL"),
                placeCount: try count("SELECT COUNT(*) FROM place")
            )
        }
    }

    func station(id: String) throws -> StationDetail? {
        try cached(.station(id)) { try loadStation(id: id) }
    }

    func history(stationID: String) throws -> StationHistory {
        try cached(.history(stationID)) { try loadHistory(stationID: stationID) }
    }

    func places(near stationID: String) throws -> [PlaceSummary] {
        try cached(.places(stationID)) { try loadPlaces(near: stationID) }
    }

    func place(id: String) throws -> PlaceDetail? {
        try cached(.place(id)) { try loadPlace(id: id) }
    }

    func line(id: String) throws -> LineProfile? {
        try cached(.line(id)) { try loadLine(id: id) }
    }

    func search(_ query: String) throws -> SearchResults {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.contains(where: { $0.isLetter || $0.isNumber }) else { return .none(trimmed) }
        return try cached(.search(trimmed.lowercased())) { try loadSearch(trimmed) }
    }

    func nearestStations(to coordinate: Coordinate, limit: Int) throws -> [NearbyStation] {
        try cached(.nearest(coordinate, limit)) { try loadNearest(to: coordinate, limit: limit) }
    }

    func allLines() throws -> [LineSummary] {
        try cached(.lines) {
            let order = "ORDER BY l.name_kind = 'official', l.kind, l.name_ja"
            return try database.rows("SELECT \(Self.lineColumns) FROM \(Self.lineTables) \(order)") {
                Self.line($0, from: 0)
            }
        }
    }

    private func count(_ sql: String) throws -> Int {
        try database.rows(sql) { $0.integer(0) }.reduce(0, +)
    }
}
