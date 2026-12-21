import CoreGraphics
import Foundation
import Testing

@testable import JRStationsMap

struct LineTraceTests {
    @Test func theNaraLineRunsOnTrackFromKyotoToNara() throws {
        let trace = LineSample.nara.trace
        let legs = trace.runs.flatMap(\.legs)
        #expect(legs.count == 20)
        #expect(!legs.contains { $0.kind == .straight })
        #expect(legs.filter { $0.kind == .borrowed }.count == 2)
        #expect(trace.paths.count == 1)
        #expect(trace.stations.count == 21)
        let stations = LineSample.naraStops.map(\.station.coordinate)
        #expect(zip(trace.stations, stations).allSatisfy { $0.meters(to: $1) <= TraceGeometry.near })
        #expect(trace.ends.map(\.point) == [trace.paths[0].first, trace.paths[0].last].compactMap { $0 })
        #expect(trace.ends.map(\.station.name.japanese) == ["京都駅", "奈良駅"])
        #expect(trace.ends.allSatisfy(\.isMain))
        #expect(trace.usesShape)
        #expect(trace.area != nil)
    }

    @Test func theKyotoLineBorrowsTheTrackOutOfKyotoStation() {
        let legs = LineSample.kyoto.trace.runs.flatMap(\.legs)
        #expect(legs.first?.kind == .borrowed)
        #expect(legs.dropFirst().allSatisfy { $0.kind == .own })
    }

    @Test func withoutAShapeTheStationsAreJoinedAndBranchesStartAtTheirJunction() {
        let trace = LineSample.suigun.trace
        #expect(!trace.usesShape)
        #expect(trace.paths.count == 2)
        let junction = LineSample.suigunStops.first { $0.station.id == LineSample.junction }?.station.coordinate
        #expect(trace.paths[1].first == junction)
        #expect(trace.paths[1].count == 10)
        let main = LineSample.suigunMain.map(\.station.coordinate)
        let branch = LineSample.suigunBranch.map(\.station.coordinate)
        #expect(trace.ends.map(\.point) == [main[0], main[main.count - 1], branch[branch.count - 1]])
        #expect(trace.ends.map(\.isMain) == [true, true, false])
    }

    @Test func linesAroundCountAsShapesToo() {
        var trace = LineSample.suigun.trace
        trace.nearby = [[Grid.at(0), Grid.at(100)]]
        #expect(trace.usesShape)
    }

    @Test func aLineWithoutStopsOrShapeHasNothingToDraw() {
        let trace = LineTrace.plan(LineProfile(line: LineSample.naraLine, stops: []), own: []) { _, _ in [] }
        #expect(trace == LineTrace())
        #expect(trace.paths.isEmpty && trace.stations.isEmpty && trace.ends.isEmpty)
        #expect(!trace.usesShape)
        #expect(trace.area == nil)
    }

    @Test func aDetachedPieceHasBothOfItsEnds() {
        let main = [LineSample.stop(1, "A", ["甲", "A"], at: [35, 135], nil), stop(2, "B", 36)]
        let part = [stop(3, "C", 37), stop(4, "D", 38)].map { $0.branching(from: "part-2") }
        let profile = LineProfile(line: LineSample.naraLine, stops: main + part)
        let trace = LineTrace.plan(profile, own: []) { _, _ in [] }
        #expect(trace.ends.map(\.station.id) == ["A", "B", "C", "D"])
        #expect(trace.ends.map(\.isMain) == [true, true, false, false])
    }

    @Test func aSingleStationIsOneEnd() {
        let profile = LineProfile(line: LineSample.naraLine, stops: [stop(1, "A", 35)])
        let trace = LineTrace.plan(profile, own: []) { _, _ in [] }
        #expect(trace.ends.map(\.station.id) == ["A"])
        #expect(trace.paths.isEmpty)
    }

    private func stop(_ sequence: Int, _ id: String, _ latitude: Double) -> LineStop {
        LineSample.stop(sequence, id, [id, id], at: [latitude, 135], nil)
    }
}

struct TraceFrameTests {
    let wide = TraceArea(south: 35, north: 35.1, west: 135, east: 137)
    let tall = TraceArea(south: 34, north: 36, west: 135, east: 135.1)

    @Test func theCardGrowsForTallLinesWithinItsLimits() {
        #expect(TraceFrame(area: wide, width: 361).size == CGSize(width: 361, height: TraceFrame.heights.lowerBound))
        #expect(TraceFrame(area: tall, width: 361).size == CGSize(width: 361, height: TraceFrame.heights.upperBound))
        let even = TraceArea(south: 35, north: 35.6, west: 135, east: 136)
        let frame = TraceFrame(area: even, width: 361)
        #expect(TraceFrame.heights.contains(frame.size.height))
        let top = frame.point(Coordinate(latitude: 35.6, longitude: 135))
        #expect(abs(top.x - TraceFrame.inset.width) < 0.001)
        #expect(abs(top.y - TraceFrame.inset.height) < 0.001)
    }

    @Test func aTallLineFillsTheHeightAndSitsInTheMiddle() {
        let frame = TraceFrame(area: tall, width: 361)
        let south = frame.point(Coordinate(latitude: 34, longitude: 135.05))
        #expect(abs(south.x - 180.5) < 0.001)
        #expect(abs(south.y - (frame.size.height - TraceFrame.inset.height)) < 0.001)
    }

    @Test func theVisibleAreaReachesTheEdgesOfTheCard() {
        let frame = TraceFrame(area: tall, width: 361)
        let corner = frame.point(Coordinate(latitude: frame.visible.north, longitude: frame.visible.west))
        #expect(abs(corner.x) < 0.001 && abs(corner.y) < 0.001)
        #expect(frame.visible.meets(tall))
        #expect(!frame.visible.meets(TraceArea(south: 34, north: 36, west: 150, east: 151)))
        #expect(frame.visible.grown(by: 0.5).west < frame.visible.west)
    }

    @Test func aSinglePointSitsInTheMiddle() throws {
        let point = Coordinate(latitude: 35, longitude: 135)
        let frame = TraceFrame(area: try #require(TraceArea([point])), width: 100)
        let placed = frame.point(point)
        #expect(abs(placed.x - 50) < 0.001)
        #expect(abs(placed.y - frame.size.height / 2) < 0.001)
        #expect(TraceArea([]) == nil)
    }
}

struct TracePlannerChainTests {
    let junction = Self.station("J", 0)

    static func station(_ id: String, _ east: Double, _ north: Double = 0) -> StationSummary {
        StationSummary(
            id: id, name: LocalizedText(japanese: id, english: id), reading: nil,
            coordinate: Grid.at(east, north), city: nil
        )
    }

    private func ids(_ stations: [StationSummary], reach: Double) -> [[String]] {
        TracePlanner.chains(stations, reach: reach).map { $0.map(\.id) }
    }

    @Test func stationsInOrderStayInOneChain() {
        let line = [junction, Self.station("A", 1_000), Self.station("B", 2_000), Self.station("C", 2_500)]
        #expect(ids(line, reach: 1) == [["J", "A", "B", "C"]])
        #expect(ids([], reach: 1).isEmpty)
        #expect(ids([junction], reach: 1) == [["J"]])
    }

    @Test func twoSpursFromOneJunctionBecomeTwoChains() {
        let spurs = [junction, Self.station("A", -3_000), Self.station("B", 2_000), Self.station("C", 3_000)]
        #expect(ids(spurs, reach: 1) == [["J", "A"], ["J", "B", "C"]])
    }

    @Test func aMainLineBreaksOnlyWhenAnotherStationIsMuchCloser() {
        let bend = [junction, Self.station("A", 3_000), Self.station("B", 1_100)]
        #expect(ids(bend, reach: TracePlanner.branchReach) == [["J", "A"], ["J", "B"]])
        #expect(ids(bend, reach: TracePlanner.mainReach) == [["J", "A", "B"]])
        let back = [junction, Self.station("A", 17_000), Self.station("B", 4_000)]
        #expect(ids(back, reach: TracePlanner.mainReach) == [["J", "A"], ["J", "B"]])
    }

    @Test func aRingOfStationsIsClosed() {
        let ring = (0..<10).map { index in
            let angle = Double(index) / 9.5 * 2 * .pi
            return Self.station("\(index)", cos(angle) * 5_000, sin(angle) * 5_000)
        }
        let run = TracePlanner.run(ring, own: []) { _, _ in [] }
        #expect(run.closing?.points == [ring[9].coordinate, ring[0].coordinate])
        #expect(run.points.last == run.points.first)
        #expect(LineTrace(runs: [run]).ends.map(\.station.id) == ["0"])
        let arc = TracePlanner.run(Array(ring.prefix(8)), own: []) { _, _ in [] }
        #expect(arc.closing == nil)
        let few = TracePlanner.run([ring[0], ring[1], ring[2]], own: []) { _, _ in [] }
        #expect(few.closing == nil)
    }

    @Test func ownAndBorrowedTrackAreJoinedWhenTheWayIsShort() {
        let start = Self.station("A", 0)
        let end = Self.station("B", 4_000)
        let own = [[Grid.at(0), Grid.at(1_900)]]
        let joined = TracePlanner.leg(from: start, to: end, own: own) { _, _ in [[Grid.at(2_000), Grid.at(4_000)]] }
        #expect(joined.kind == .bridged)
        let round = [[Grid.at(0), Grid.at(0, 9_000), Grid.at(2_500, 9_000), Grid.at(2_500)]]
        let detour = TracePlanner.leg(from: start, to: end, own: round) { _, _ in [[Grid.at(4_000), Grid.at(6_000)]] }
        #expect(detour.kind == .straight)
    }
}

struct TraceSpikeTests {
    @Test func aTrackThatRunsPastTheStationAndBackIsCut() {
        let path = [Grid.at(0), Grid.at(1_000), Grid.at(1_400, 5), Grid.at(900, 10), Grid.at(900, 2_000)]
        let clean = TraceGeometry.withoutSpikes(path)
        #expect(clean == [path[0], path[3], path[4]] || clean == [path[0], path[1], path[3], path[4]])
        #expect(TraceGeometry.length(clean) < TraceGeometry.length(path) - 700)
    }

    @Test func bendsAndRepeatedEndsAreKept() {
        let bend = [Grid.at(0), Grid.at(1_000), Grid.at(1_000, 1_000), Grid.at(0, 1_000)]
        #expect(TraceGeometry.withoutSpikes(bend) == bend)
        #expect(TraceGeometry.withoutSpikes([Grid.at(0), Grid.at(0), Grid.at(500)]) == [Grid.at(0), Grid.at(500)])
        #expect(TraceGeometry.withoutSpikes([]).isEmpty)
    }

    @Test func aLongWayBackIsNotASpike() {
        let turn = [Grid.at(0), Grid.at(9_000), Grid.at(2_000, 100)]
        #expect(TraceGeometry.withoutSpikes(turn) == turn)
    }
}
