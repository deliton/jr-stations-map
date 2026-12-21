import Foundation

struct StationSummary: Identifiable, Hashable, Sendable {
    let id: String
    let name: LocalizedText
    let reading: String?
    let coordinate: Coordinate
    let city: LocalizedText?
}

struct StationOperator: Identifiable, Hashable, Sendable {
    let id: String
    let name: LocalizedText
}

struct OtherLine: Hashable, Sendable {
    let operatorName: LocalizedText?
    let lineName: LocalizedText
}

struct StationDetail: Identifiable, Hashable, Sendable {
    let summary: StationSummary
    let prefecture: LocalizedText?
    let opened: String?
    let buildingYear: Int?
    let about: LocalizedText?
    let codes: [String]
    let operators: [StationOperator]
    let lines: [StationLine]
    let otherLines: [OtherLine]
    let photos: [Photo]

    var id: String { summary.id }

    var openedYear: Int? {
        opened.flatMap { Int($0.prefix(4)) }
    }
}

struct NearbyStation: Identifiable, Hashable, Sendable {
    let station: StationSummary
    let meters: Double

    var id: String { station.id }
}
