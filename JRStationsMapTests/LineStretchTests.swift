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

    static func ids(_ stretch: LineStretch) -> [String?] {
        (stretch.center - 1...stretch.center + 1).map { stretch.stop(at: $0)?.station.id }
    }

    @Test func theStretchOpensOnTheStationWithItsNeighbours() throws {
        let stretch = try #require(LineStretch(stops: Self.stops, stationID: "kyoto"))
        #expect(Self.ids(stretch) == ["yamashina", "kyoto", "nishioji"])
        #expect((0...2).map { stretch.cell(at: $0).role } == [.previous, .current, .next])
        #expect((0...3).map { stretch.cell(at: $0).isVisible } == [true, true, true, false])
        #expect((0...2).map(stretch.isHere) == [false, true, false])
        #expect(stretch.window == [-1, 0, 1, 2, 3, 4])
        #expect(stretch.position == 2)
        #expect(stretch.isCentered)
        #expect(!stretch.atStart)
        #expect(!stretch.atEnd)
    }

    @Test func theFirstStationHasAnEmptySlotBeforeIt() throws {
        let stretch = try #require(LineStretch(stops: Self.stops, stationID: "yamashina"))
        let before = stretch.cell(at: -1)
        #expect(before.stop == nil)
        #expect(!before.hasLineBefore)
        #expect(!before.hasLineAfter)
        #expect(!stretch.cell(at: 0).hasLineBefore)
        #expect(stretch.cell(at: 0).hasLineAfter)
        #expect(!stretch.canOpen(-1))
        #expect(stretch.atStart)
    }

    @Test func theInformationChangesOnlyWhenTheDotArrives() throws {
        var stretch = try #require(LineStretch(stops: Self.stops, stationID: "kyoto"))
        stretch.depart(to: 2)
        #expect(stretch.isMoving)
        #expect(stretch.focus == 2)
        #expect(stretch.center == 1)
        #expect(stretch.position == 2)
        #expect(stretch.cell(at: 1).isSelected)
        stretch.arrive()
        #expect(stretch.position == 3)
        #expect(stretch.cell(at: 2).isSelected)
        #expect(stretch.center == 1)
        stretch.settle()
        #expect(stretch.isCentered)
        #expect(Self.ids(stretch) == ["kyoto", "nishioji", "katsuragawa"])
    }

    @Test func quickStepsKeepTheDotOneStopFromTheMiddleAndStopAtTheEnds() throws {
        var stretch = try #require(LineStretch(stops: Self.stops, stationID: "yamashina"))
        for _ in 0..<6 {
            stretch.depart(to: stretch.focus + 1)
            #expect(abs(stretch.focus - stretch.center) == 1)
        }
        #expect(stretch.focus == 3)
        #expect(stretch.moves == 3)
        #expect(stretch.atEnd)
        stretch.settle()
        #expect(Self.ids(stretch) == ["nishioji", "katsuragawa", nil])
        #expect(!stretch.cell(at: 3).hasLineAfter)
        stretch.returnHere()
        #expect(stretch.focus == 0)
        #expect(stretch.isCentered)
    }

    @Test func onlyAnEmptyDotOpensAndNothingMovesWhileLeaving() throws {
        var stretch = try #require(LineStretch(stops: Self.stops, stationID: "kyoto"))
        #expect((0...3).map(stretch.canOpen) == [true, false, true, true])
        stretch.depart(to: 0, leaving: true)
        #expect((0...3).allSatisfy { !stretch.canMove(to: $0) })
        stretch.depart(to: 2)
        #expect(stretch.focus == 0)
        let landed = stretch.landed()
        #expect(landed.here == 0)
        #expect(landed.center == 1)
        #expect(landed.position == 1)
        #expect(landed.canMove(to: 1))
    }

    @Test func aLoopHasNoEnds() throws {
        var stretch = try #require(LineStretch(stops: Self.stops, stationID: "yamashina", isLoop: true))
        #expect(Self.ids(stretch) == ["katsuragawa", "yamashina", "kyoto"])
        #expect(!stretch.atStart)
        #expect(stretch.window.count == 9)
        stretch.depart(to: -1)
        stretch.settle()
        #expect(stretch.position == 4)
        #expect(stretch.landed().here == 3)
        #expect(stretch.isHere(4))
        #expect(!stretch.atEnd)
    }

    @Test func aBranchStationFollowsTheMainLineToItsJunction() throws {
        let branch = ["fushimi", "uji"].enumerated().map { index, id in
            LineStop(station: StationSample.summary(id, id, id), sequence: index + 5, code: nil, branch: "kyoto")
        }
        let uno = StationSample.summary("uno", "uno", "uno")
        let part = LineStop(station: uno, sequence: 9, code: nil, branch: "part-2")
        let stops = Self.stops + branch + [part]
        let main = try #require(LineStretch(stops: stops, stationID: "katsuragawa"))
        #expect(main.stops.map(\.station.id) == ["yamashina", "kyoto", "nishioji", "katsuragawa"])
        #expect(main.atEnd)
        #expect(!main.isOnBranch)
        let side = try #require(LineStretch(stops: stops, stationID: "fushimi"))
        #expect(side.stops.map(\.station.id) == ["yamashina", "kyoto", "fushimi", "uji"])
        #expect(side.isOnBranch)
        let apart = try #require(LineStretch(stops: stops, stationID: "uno"))
        #expect(apart.stops.map(\.station.id) == ["uno"])
        #expect(!apart.isOnBranch)
        let item = try #require(
            StationLineItem(profile: LineProfile(line: StationSample.kyotoLine, stops: stops), stationID: "fushimi")
        )
        #expect(item.directions.end?.english == "uji")
    }

    static func side(
        _ ids: [String], from sequence: Int, key: String, junction: String, to end: String?
    ) -> [LineStop] {
        ids.enumerated().map { index, id in
            LineStop(
                station: StationSample.summary(id, id, id), sequence: sequence + index, code: nil, branch: key,
                junction: junction, rejoins: end
            )
        }
    }

    @Test func aTrackThatComesBackGoesOnAlongTheMainLine() throws {
        let track = Self.side(["tofukuji", "inari"], from: 5, key: "kyoto", junction: "kyoto", to: "katsuragawa")
        let stretch = try #require(LineStretch(stops: Self.stops + track, stationID: "inari"))
        #expect(stretch.stops.map(\.station.id) == ["yamashina", "kyoto", "tofukuji", "inari", "katsuragawa"])
        #expect(!stretch.isOnBranch)
    }

    @Test func twoBranchesOfOneStationAndABranchOfABranchKeepTheirOwnWay() throws {
        let stops =
            Self.stops + Self.side(["fushimi", "uji"], from: 5, key: "kyoto", junction: "kyoto", to: nil)
            + Self.side(["saiin"], from: 7, key: "kyoto-2", junction: "kyoto", to: nil)
            + Self.side(["nara"], from: 8, key: "fushimi", junction: "fushimi", to: nil)
        let second = try #require(LineStretch(stops: stops, stationID: "saiin"))
        #expect(second.stops.map(\.station.id) == ["yamashina", "kyoto", "saiin"])
        let deep = try #require(LineStretch(stops: stops, stationID: "nara"))
        #expect(deep.stops.map(\.station.id) == ["yamashina", "kyoto", "fushimi", "nara"])
        #expect(deep.isOnBranch)
    }

    @Test func stopNamesDropTheStationWord() {
        #expect(StopName.short("Yamashina Station") == "Yamashina")
        #expect(StopName.short("山科駅") == "山科")
        #expect(StopName.short("駅") == "駅")
        #expect(StopName.short("Station") == "Station")
        #expect(StopName.short(StationSample.kyotoSummary.name).english == "Kyōto")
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
