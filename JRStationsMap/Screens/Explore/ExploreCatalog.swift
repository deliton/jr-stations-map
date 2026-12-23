import Foundation

struct ExploreCatalog: Hashable {
    let places: [Place]

    init(places: [PlaceSummary]) {
        self.places = places.map(Place.init(summary:))
    }

    var filters: [PlaceFilter] {
        let present = PlaceFilter.allCases.filter { filter in
            filter != .all && places.contains { filter.matches($0.category) }
        }
        return present.count > 1 ? [.all] + present : []
    }

    func places(for filter: PlaceFilter) -> [Place] {
        places.filter { filter.matches($0.category) }
    }
}

extension Place {
    init(summary: PlaceSummary) {
        self.init(
            id: summary.id,
            name: summary.name,
            category: PlaceKind(summary.category).category,
            distances: Self.distances(for: summary),
            note: Self.note(for: summary),
            photo: summary.photo
        )
    }

    static func distances(for summary: PlaceSummary) -> [TravelDistance] {
        if let stops = summary.stops {
            return [.stops(stops)]
        }
        if let minutes = summary.ferryMinutes {
            return [.ferry(minutes: minutes)]
        }
        return [.walk(minutes: summary.walkMinutes), .meters(Double(summary.meters))]
    }

    static func note(for summary: PlaceSummary) -> LocalizedText? {
        guard summary.stops != nil, let via = summary.via else { return nil }
        return LocalizedText(
            japanese: "\(via.japanese)から徒歩\(summary.walkMinutes)分",
            english: "\(summary.walkMinutes) min walk from \(via.english)"
        )
    }
}
