import Foundation
import Testing

@testable import JRStationsMap

extension StationLibrary {
    func openStationIDs() throws -> [String] {
        try database.rows(
            """
            SELECT id FROM station WHERE status = 'open' AND parent_id IS NULL
            AND id IN (SELECT station_id FROM line_station) ORDER BY id
            """
        ) { $0.text(0) }
    }
}

struct StationHeaderDataTests {
    static let frame = ExploreMapFrame(width: 393, topInset: 59)

    @Test func everyStationWithADatedHistoryEndsInThePresentCard() async throws {
        let library = try StationLibrary.bundled()
        var cards = 0
        var undated: [String] = []
        for id in try await library.openStationIDs() {
            let page = HistoryPage(history: try await library.history(stationID: id))
            guard page.hasTimeline else {
                undated.append(id)
                continue
            }
            for language in ["ja", "en"] {
                let moments = page.timeline(for: Locale(identifier: language))
                #expect(moments.present != nil, "\(id) in \(language)")
                let kept = moments.past.count + moments.upcoming.count + (moments.present?.isNow == true ? 0 : 1)
                #expect(kept == page.events.count, "\(id) in \(language)")
            }
            cards += 1
        }
        #expect(cards > 4_000)
        #expect(undated.count < 30, "\(undated.count) stations without a date: \(undated)")
    }

    @Test func kyotosMapShowsItsLandmarksAndItsLines() async throws {
        let library = try StationLibrary.bundled()
        let content = try #require(try await StationContent.load(id: StationScreenTests.kyoto, from: library))
        let plan = ExploreMapPlan(
            station: content.detail.summary.coordinate, places: content.places, frame: Self.frame
        )
        let names = plan.places.map(\.name.japanese)
        #expect(plan.places.count == ExploreMapPlan.goal, "\(names)")
        #expect(names.contains("東本願寺"), "\(names)")
        #expect(names.contains("東寺"), "\(names)")
        let nearest = content.tracks.flatMap(\.points).map { $0.meters(to: content.detail.summary.coordinate) }.min()
        #expect((nearest ?? .infinity) < 500)
        #expect(Set(content.tracks.map(\.line)).count >= 4)
    }
}
