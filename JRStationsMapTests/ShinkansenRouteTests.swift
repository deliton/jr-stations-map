import CoreGraphics
import Testing

@testable import JRStationsMap

struct ShinkansenRouteTests {
    static let screen = CGRect(x: 0, y: 0, width: 400, height: 800)

    static func points(_ pairs: (Double, Double)...) -> [CGPoint] {
        pairs.map { CGPoint(x: $0.0, y: $0.1) }
    }

    static func piece(_ line: String, _ pairs: (Double, Double)...) -> ShinkansenPiece {
        ShinkansenPiece(lineID: line, points: pairs.map { CGPoint(x: $0.0, y: $0.1) })
    }

    @Test func piecesOfOneLineBecomeOneRoute() {
        let joined = ShinkansenRoute.joined([
            Self.piece("a", (0, 0), (10, 0)), Self.piece("a", (10, 1), (20, 0)), Self.piece("a", (90, 0), (99, 0)),
            Self.piece("b", (99, 0), (120, 0)), Self.piece("b", (1, 1)),
        ])
        let expected = [
            Self.points((0, 0), (10, 0), (20, 0)), Self.points((90, 0), (99, 0)), Self.points((99, 0), (120, 0)),
        ]
        #expect(joined == expected)
    }

    @Test func crowdedPointsAreDroppedButTheEndsStay() {
        let path = Self.points((0, 0), (0.5, 0), (1, 0), (2, 0), (2.2, 0), (10, 0), (10.1, 0))
        #expect(ShinkansenRoute.thinned(path) == Self.points((0, 0), (2, 0), (10, 0), (10.1, 0)))
        #expect(ShinkansenRoute.thinned(Self.points((0, 0), (0.1, 0))).count == 2)
        #expect(ShinkansenRoute.thinned([]).isEmpty)
    }

    @Test func onlyTheStretchesOnTheScreenAreKept() {
        let path = Self.points((-900, 50), (-500, 50), (-10, 50), (300, 50), (900, 50), (900, 700), (300, 700))
        let expected = [Self.points((-10, 50), (300, 50), (900, 50)), Self.points((900, 700), (300, 700))]
        #expect(ShinkansenRoute.visible(path, in: Self.screen) == expected)
        #expect(ShinkansenRoute.visible(Self.points((-50, 300), (900, 300)), in: Self.screen).count == 1)
        #expect(ShinkansenRoute.visible(Self.points((500, 0), (600, 800)), in: Self.screen).isEmpty)
    }

    @Test func aStubTooShortForTheLightIsLeftOut() {
        let stub = Self.piece("a", (0, 0), (20, 0))
        let line = Self.piece("b", (0, 100), (200, 100))
        #expect(ShinkansenRoute.routes([stub, line], in: Self.screen) == [line.points])
    }

    @Test func theWindBlowsOnTheRightOfTheLine() {
        let east = ShinkansenRoute.beside(Self.points((0, 10), (50, 10), (100, 10)), by: 7.5)
        #expect(east == Self.points((0, 17.5), (50, 17.5), (100, 17.5)))
        let south = ShinkansenRoute.beside(Self.points((10, 0), (10, 90)), by: 7.5)
        #expect(south == Self.points((2.5, 0), (2.5, 90)))
        #expect(ShinkansenRoute.beside(Self.points((1, 1)), by: 5).count == 1)
    }

    @Test func distancesAreMeasuredToTheSegments() {
        let path = Self.points((0, 0), (100, 0), (100, 0))
        #expect(ShinkansenRoute.length(path) == 100)
        #expect(ShinkansenRoute.distance(from: CGPoint(x: 50, y: 12), to: path) == 12)
        #expect(ShinkansenRoute.distance(from: CGPoint(x: 103, y: 4), to: path) == 5)
        #expect(ShinkansenRoute.distance(from: .zero, to: []) == .infinity)
    }
}
