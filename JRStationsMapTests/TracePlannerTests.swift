import Foundation
import Testing

@testable import JRStationsMap

struct TracePlannerTests {
    struct Unavailable: Error {}

    static func station(_ id: String, _ coordinate: Coordinate) -> StationSummary {
        StationSummary(
            id: id, name: LocalizedText(japanese: id, english: id), reading: nil, coordinate: coordinate, city: nil
        )
    }

    let track = [Grid.at(0), Grid.at(3_000)]
    let start = Self.station("A", Grid.at(100, 50))
    let middle = Self.station("B", Grid.at(1_500, 50))
    let end = Self.station("C", Grid.at(2_900, 50))

    @Test func ownTrackComesFirstAndNothingIsBorrowed() {
        var asked = 0
        let leg = TracePlanner.leg(from: start, to: end, own: [track]) { _, _ in
            asked += 1
            return []
        }
        #expect(leg.kind == .own)
        #expect(asked == 0)
        #expect(Grid.close(leg.points.first, Grid.at(100)) && Grid.close(leg.points.last, Grid.at(2_900)))
    }

    @Test func trackFromAnotherLineIsBorrowedWhenTheLineHasNone() {
        var asked: [String] = []
        let leg = TracePlanner.leg(from: start, to: end, own: []) { first, second in
            asked = [first.id, second.id]
            return [track]
        }
        #expect(leg.kind == .borrowed)
        #expect(asked == ["A", "C"])
    }

    @Test func aGapInTheLinesOwnTrackIsBridged() {
        let pieces = [[Grid.at(0), Grid.at(1_000)], [Grid.at(1_500), Grid.at(3_000)]]
        let leg = TracePlanner.leg(from: start, to: end, own: pieces) { _, _ in [] }
        #expect(leg.kind == .bridged)
        #expect(Grid.close(leg.points.last, Grid.at(2_900)))
    }

    @Test func withNoTrackTheStationsAreJoinedStraight() {
        let leg = TracePlanner.leg(from: start, to: end, own: []) { _, _ in [] }
        #expect(leg == TraceLeg(kind: .straight, points: [start.coordinate, end.coordinate]))
    }

    @Test func aFailedLookupOfOtherLinesIsReported() {
        #expect(throws: Unavailable.self) {
            try TracePlanner.leg(from: start, to: end, own: []) { _, _ in throw Unavailable() }
        }
    }

    @Test func theDotsAreWhereTheLegsMeetTheTrack() {
        let run = TracePlanner.run([start, middle, end], own: [track]) { _, _ in [] }
        #expect(run.legs.count == 2)
        #expect(run.dots.count == 3)
        #expect(run.points.first == run.dots.first)
        #expect(run.points.last == run.dots.last)
        #expect(zip(run.dots, [Grid.at(100), Grid.at(1_500), Grid.at(2_900)]).allSatisfy { Grid.close($0, $1) })
    }

    @Test func aSingleStationIsADotAndNoStationsIsNothing() {
        let single = TracePlanner.run([start], own: [track]) { _, _ in [] }
        #expect(single == TraceRun(stations: [start], legs: []))
        #expect(single.dots == [start.coordinate])
        #expect(TracePlanner.run([], own: [track]) { _, _ in [] }.dots.isEmpty)
    }

    @Test func aBranchRunStartsAtItsJunction() {
        let runs = TracePlanner.stationRuns(of: LineSample.suigun).flatMap { $0 }
        #expect(runs.map(\.count) == [6, 6])
        #expect(runs[1].first?.id == LineSample.junction)
        #expect(runs[0].first?.id == LineSample.suigunMain.first?.station.id)
    }
}
