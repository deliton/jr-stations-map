import Foundation
import Testing

@testable import JRStationsMap

enum Grid {
    static let origin = Coordinate(latitude: 35, longitude: 135)
    static let metersPerDegree = 6_371_000 * Double.pi / 180

    static func at(_ east: Double, _ north: Double = 0) -> Coordinate {
        let scale = cos(origin.latitude * .pi / 180) * metersPerDegree
        return Coordinate(
            latitude: origin.latitude + north / metersPerDegree,
            longitude: origin.longitude + east / scale
        )
    }

    static func close(_ first: Coordinate?, _ second: Coordinate?, within meters: Double = 1) -> Bool {
        guard let first, let second else { return false }
        return first.meters(to: second) <= meters
    }
}

struct TraceGeometryTests {
    let straight = [Grid.at(0), Grid.at(1_000), Grid.at(2_000)]
    let loop = [Grid.at(0), Grid.at(2_000), Grid.at(2_000, 2_000), Grid.at(0, 2_000), Grid.at(0)]

    @Test func encodedPiecesWithOnePointAreDropped() {
        let pieces = TraceGeometry.pieces(["_p~iF~ps|U_ulLnnqC_mqNvxq`@", "_p~iF~ps|U"])
        #expect(pieces.count == 1)
        #expect(pieces.first?.count == 3)
    }

    @Test func aPointProjectsOntoTheNearestSegment() {
        let hit = TraceGeometry.project(Grid.at(1_500, 100), on: straight)
        #expect(hit.segment == 1)
        #expect(abs(hit.fraction - 0.5) < 0.001)
        #expect(abs(hit.distance - 100) < 0.5)
        #expect(Grid.close(TraceGeometry.point(on: straight, at: hit), Grid.at(1_500)))
    }

    @Test func aRepeatedPointCountsAsTheStartOfItsSegment() {
        let hit = TraceGeometry.project(Grid.at(0, 50), on: [Grid.at(0), Grid.at(0)])
        #expect(hit.fraction == 0)
        #expect(abs(hit.distance - 50) < 0.5)
    }

    @Test func aTrackThatPassesTwiceGivesTwoHits() {
        let outAndBack = [Grid.at(0), Grid.at(3_000), Grid.at(3_000, 100), Grid.at(0, 100)]
        let hits = TraceGeometry.hits(Grid.at(1_000, 50), on: outAndBack)
        #expect(hits.map(\.segment) == [0, 2])
        #expect(TraceGeometry.hits(Grid.at(1_000, 900), on: outAndBack).isEmpty)
    }

    @Test func aSliceRunsEitherWay() {
        let start = TraceGeometry.project(Grid.at(500), on: straight)
        let end = TraceGeometry.project(Grid.at(1_500), on: straight)
        let forward = TraceGeometry.slice(straight, from: start, to: end)
        #expect(forward.count == 3)
        #expect(Grid.close(forward.first, Grid.at(500)) && Grid.close(forward.last, Grid.at(1_500)))
        let backward = TraceGeometry.slice(straight, from: end, to: start)
        #expect(backward == forward.reversed())
        #expect(abs(TraceGeometry.length(forward) - 1_000) < 1)
    }

    @Test func anOpenTrackHasOneRouteAndALoopHasTwo() {
        let start = TraceGeometry.project(Grid.at(100), on: loop)
        let end = TraceGeometry.project(Grid.at(0, 100), on: loop)
        #expect(TraceGeometry.routes(on: straight, from: start, to: start).count == 1)
        let routes = TraceGeometry.routes(on: loop, from: start, to: end)
        #expect(routes.count == 2)
        let lengths = routes.map(TraceGeometry.length)
        #expect(lengths[0] > 7_000)
        #expect(lengths[1] < 300)
        let back = TraceGeometry.routes(on: loop, from: end, to: start).map(TraceGeometry.length)
        #expect(back[1] < 300)
    }

    @Test func aSpanTakesTheShortWayRoundALoop() throws {
        let path = try #require(TraceGeometry.span(from: Grid.at(500), to: Grid.at(0, 500), in: [loop]))
        #expect(abs(TraceGeometry.length(path) - 1_000) < 1)
        #expect(Grid.close(path.first, Grid.at(500)) && Grid.close(path.last, Grid.at(0, 500)))
    }

    @Test func aSpanNeedsBothStationsNearTheSamePiece() {
        let far = [Grid.at(5_000), Grid.at(6_000)]
        #expect(TraceGeometry.span(from: Grid.at(100), to: Grid.at(5_500), in: [straight, far]) == nil)
        #expect(TraceGeometry.span(from: Grid.at(100), to: Grid.at(100, 900), in: [straight]) == nil)
    }

    @Test func theNearestPieceMustBeWithinReach() {
        #expect(TraceGeometry.nearest(Grid.at(100, 900), in: [straight]) == nil)
        let far = [Grid.at(5_000), Grid.at(6_000)]
        let anchor = TraceGeometry.nearest(Grid.at(100, 10), in: [far, straight])
        #expect(anchor?.piece == straight)
        #expect(anchor?.hit.segment == 0)
    }

    @Test func theTipFacingTheTargetIsChosen() {
        #expect(TraceGeometry.tip(of: straight, toward: Grid.at(-500)) == TraceGeometry.head)
        #expect(TraceGeometry.tip(of: straight, toward: Grid.at(2_500)).segment == 1)
    }

    @Test func aGapBetweenPiecesIsBridgedAtTheirEnds() throws {
        let first = [Grid.at(0), Grid.at(1_000)]
        let second = [Grid.at(1_500), Grid.at(3_000)]
        let path = try #require(TraceGeometry.bridge(from: Grid.at(100), to: Grid.at(2_900), in: [first, second]))
        #expect(Grid.close(path.first, Grid.at(100)) && Grid.close(path.last, Grid.at(2_900)))
        #expect(abs(TraceGeometry.length(path) - 2_800) < 1)
    }

    @Test func aBranchIsBridgedWhereItLeavesTheMainTrack() throws {
        let main = [Grid.at(0), Grid.at(3_000)]
        let branch = [Grid.at(1_500, 100), Grid.at(1_500, 3_000)]
        let far = Grid.at(1_500, 2_900)
        let path = try #require(TraceGeometry.bridge(from: Grid.at(100), to: far, in: [main, branch]))
        #expect(path.contains { Grid.close($0, Grid.at(1_500)) })
        #expect(abs(TraceGeometry.length(path) - 4_300) < 2)
        let back = try #require(TraceGeometry.bridge(from: far, to: Grid.at(100), in: [branch, main]))
        #expect(abs(TraceGeometry.length(back) - 4_300) < 2)
    }

    @Test func nothingNearMeansNoBridge() {
        #expect(TraceGeometry.bridge(from: Grid.at(100, 900), to: Grid.at(1_900), in: [straight]) == nil)
        #expect(TraceGeometry.bridge(from: Grid.at(100), to: Grid.at(1_900, 900), in: [straight]) == nil)
    }
}
