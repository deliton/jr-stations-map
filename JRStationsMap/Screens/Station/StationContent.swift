import Foundation

struct StationContent: Hashable, Sendable {
    let detail: StationDetail
    let lines: [StationLineItem]
    let fact: TownFact?
    let history: StationHistory
    let places: [PlaceSummary]
    var tracks: [StationTrack] = []

    var hasPlaces: Bool { !places.isEmpty }

    var hasHistory: Bool { !history.isEmpty }

    static func load(id: String, from store: (any StationStore)?) async throws -> StationContent? {
        guard let store, let detail = try await store.station(id: id) else { return nil }
        let history = try await store.history(stationID: id)
        return StationContent(
            detail: detail,
            lines: try await lineItems(for: detail, from: store),
            fact: TownFact(town: history.town),
            history: history,
            places: try await store.places(near: id),
            tracks: try await tracks(for: detail, from: store)
        )
    }

    func credits(for section: String) -> ScreenCredits {
        switch section {
        case Segment.history.id:
            return ScreenCredits(sources: HistoryPage.sources(of: history))
        case Segment.explore.id:
            return ScreenCredits(places: places, lineShapes: !tracks.isEmpty)
        default:
            let about = detail.about == nil ? [] : history.sources
            return ScreenCredits(photos: detail.photos, sources: about + [fact?.source].compactMap { $0 })
        }
    }

    static func lineItems(for detail: StationDetail, from store: any StationStore) async throws -> [StationLineItem] {
        var found: [StationLineItem] = []
        for entry in detail.lines {
            guard let profile = try await store.line(id: entry.id) else { continue }
            if let item = StationLineItem(profile: profile, stationID: detail.id) {
                found.append(item)
            }
        }
        return found
    }
}

enum StationFacts {
    static var englishList: ListFormatStyle<StringStyle, [String]> {
        ListFormatStyle<StringStyle, [String]>.list(type: .and).locale(Locale(identifier: "en"))
    }

    static func stats(for detail: StationDetail, lineCount: Int) -> [Stat] {
        var stats: [Stat] = []
        if let year = detail.openedYear {
            stats.append(Stat(id: "opened", label: "開業", value: .year(YearSpan(start: year))))
        }
        if let year = detail.buildingYear {
            stats.append(Stat(id: "building", label: "駅舎", value: .year(YearSpan(start: year))))
        }
        if lineCount > 0 {
            stats.append(Stat(id: "jr-lines", label: "JR路線", value: .count(lineCount)))
        }
        return stats
    }

    static func eyebrow(for detail: StationDetail) -> LocalizedText {
        if let city = detail.summary.city {
            return city
        }
        if let prefecture = detail.prefecture {
            return prefecture
        }
        return detail.summary.name
    }

    static func subtitle(for detail: StationDetail) -> LocalizedText {
        let names = detail.operators.map(\.name)
        let japanese = names.map(\.japanese).joined(separator: "・")
        let english = names.map(\.english).formatted(StationFacts.englishList)
        let reading = detail.summary.reading.map { [$0] } ?? []
        return LocalizedText(
            japanese: (reading + [japanese]).filter { !$0.isEmpty }.joined(separator: " · "),
            english: (reading + [english]).filter { !$0.isEmpty }.joined(separator: " · ")
        )
    }

    static func otherLines(_ lines: [OtherLine]) -> LocalizedText? {
        guard !lines.isEmpty else { return nil }
        let japanese = lines.map { ($0.operatorName?.japanese ?? "") + $0.lineName.japanese }
        let english = lines.map { line in
            [line.operatorName?.english, line.lineName.english].compactMap { $0 }.joined(separator: " ")
        }
        return LocalizedText(
            japanese: "この駅にはほかに" + japanese.joined(separator: "、") + "も乗り入れています。",
            english: "Also at this station: " + english.formatted(englishList) + "."
        )
    }
}
