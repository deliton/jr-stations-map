import Testing

@testable import JRStationsMap

struct LineStretchTests {
    static let stops = ["yamashina", "kyoto", "nishioji", "katsuragawa"].enumerated().map { index, id in
        LineStop(
            station: StationSummary(
                id: id,
                name: LocalizedText(japanese: id, english: id),
                reading: nil,
                coordinate: Coordinate(latitude: 35, longitude: 135),
                city: nil
            ),
            sequence: index + 1,
            code: nil
        )
    }

    @Test func aStationNotOnTheLineHasNoStretch() {
        #expect(LineStretch(stops: Self.stops, stationID: "nara") == nil)
    }

    @Test func theStretchOpensOnTheStationWithItsNeighbours() throws {
        let stretch = try #require(LineStretch(stops: Self.stops, stationID: "kyoto"))
        #expect(stretch.slots.map(\.stop?.station.id) == ["yamashina", "kyoto", "nishioji"])
        #expect(stretch.slots.map(\.role) == [.previous, .current, .next])
        #expect(stretch.slots.map(\.isHere) == [false, true, false])
        #expect(stretch.position == 2)
        #expect(stretch.isAtHere)
        #expect(!stretch.atStart)
        #expect(!stretch.atEnd)
    }

    @Test func theFirstStationHasAnEmptySlotBeforeIt() throws {
        let stretch = try #require(LineStretch(stops: Self.stops, stationID: "yamashina"))
        let first = try #require(stretch.slots.first)
        #expect(first.stop == nil)
        #expect(!first.hasLineBefore)
        #expect(!stretch.slots[1].hasLineBefore)
        #expect(stretch.slots[1].hasLineAfter)
        #expect(stretch.atStart)
    }

    @Test func steppingMovesTheFocusAndStopsAtTheEnds() throws {
        var stretch = try #require(LineStretch(stops: Self.stops, stationID: "kyoto"))
        stretch.stepBack()
        stretch.stepBack()
        #expect(stretch.focus == 0)
        for _ in 0..<5 {
            stretch.stepForward()
        }
        #expect(stretch.focus == 3)
        #expect(stretch.atEnd)
        #expect(stretch.slots.map(\.stop?.station.id) == ["nishioji", "katsuragawa", nil])
        #expect(!stretch.slots[1].hasLineAfter)
        #expect(!stretch.isAtHere)
        stretch.returnHere()
        #expect(stretch.focus == 1)
    }

    @Test func stopNamesDropTheStationWord() {
        #expect(StopName.short("Yamashina Station") == "Yamashina")
        #expect(StopName.short("山科駅") == "山科")
        #expect(StopName.short("駅") == "駅")
        #expect(StopName.short("Station") == "Station")
    }

    @Test func aLineShowsOnlyTheDirectionsYouCanTravelFromHere() throws {
        let lines = StationSample.lines
        let kyotoLine = try #require(lines.first)
        #expect(kyotoLine.directions.start?.english == "Maibara")
        #expect(kyotoLine.directions.end?.english == "Ōsaka")
        let naraLine = try #require(lines.last)
        #expect(naraLine.directions.start == nil)
        #expect(naraLine.directions.end?.english == "Nara")
    }
}
