import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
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
        let east = ShinkansenRoute.beside(Self.points((0, 10), (50, 10), (100, 10)), by: [7.5, 10])
        #expect(east == [Self.points((0, 17.5), (50, 17.5), (100, 17.5)), Self.points((0, 20), (50, 20), (100, 20))])
        let south = ShinkansenRoute.beside(Self.points((10, 0), (10, 90)), by: [7.5])
        #expect(south == [Self.points((2.5, 0), (2.5, 90))])
        #expect(ShinkansenRoute.beside(Self.points((1, 1)), by: [5, 6]).map(\.count) == [1, 1])
    }

    @Test func distancesAreMeasuredToTheSegments() {
        let path = Self.points((0, 0), (100, 0), (100, 0))
        #expect(ShinkansenRoute.length(path) == 100)
        #expect(ShinkansenRoute.passes(path, within: 12.5, of: CGPoint(x: 50, y: 12)))
        #expect(!ShinkansenRoute.passes(path, within: 11.5, of: CGPoint(x: 50, y: 12)))
        #expect(ShinkansenRoute.passes(path, within: 5.5, of: CGPoint(x: 103, y: 4)))
        #expect(!ShinkansenRoute.passes(path, within: 4.5, of: CGPoint(x: 103, y: 4)))
        #expect(!ShinkansenRoute.passes([], within: 100, of: .zero))
    }

    @Test func theSilverChangesToneAlongTheLineWithoutGaps() {
        let route = Self.points((0, 0), (10, 0), (20, 0), (30, 0), (40, 0))
        let bands = ShinkansenRail.bands([route]) { $0.x < 20 ? 0 : 1 }
        #expect(bands.count == ShinkansenRail.tones)
        #expect(bands[0] == [Self.points((0, 0), (10, 0), (20, 0))])
        #expect(bands[ShinkansenRail.tones - 1] == [Self.points((20, 0), (30, 0), (40, 0))])
        #expect(bands.dropFirst().dropLast().allSatisfy { $0.isEmpty })
        let reds = (0..<ShinkansenRail.tones).map { ShinkansenRail.color($0).components?.first ?? 0 }
        #expect(reds == reds.sorted())
        #expect(Set(reds).count == ShinkansenRail.tones)
    }

    @Test func aTrackSharedByTwoLinesIsLitOnce() {
        let shared = [Self.place(1), Self.place(2), Self.place(3)]
        let lines = [
            Self.path("a", shared), Self.path("b", [Self.place(0)] + shared + [Self.place(4), Self.place(5)]),
            Self.path("c", shared.reversed()), Self.path("d", [Self.place(6), Self.place(7)], kind: .conventional),
        ]
        let lit = ExpressPath.unshared(lines)
        #expect(lit.map(\.id) == ["a 0", "b 0", "b 1"])
        #expect(lit.map(\.coordinates.count) == [3, 2, 3])
    }

    @Test func theLinesOutOfTokyoAreLitOnceWhereTheyShareTheTrack() {
        let model = StationMapModel.bundled()
        let span = MKCoordinateSpan(latitudeDelta: 0.43, longitudeDelta: 0.43)
        model.show(
            MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 35.63, longitude: 139.68), span: span))
        let legs = model.express.flatMap { path in
            zip(path.coordinates, path.coordinates.dropFirst()).map { ExpressPath.leg($0, $1) }
        }
        let all = model.lines.filter { $0.kind == .shinkansen }.reduce(0) { $0 + $1.coordinates.count - 1 }
        #expect(Set(legs).count == legs.count)
        #expect(legs.count < all)
        #expect(Set(model.express.map(\.id)).count == model.express.count)
    }

    static func place(_ step: Double) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: 35, longitude: 139 + step / 100)
    }

    static func path(
        _ id: String, _ track: [CLLocationCoordinate2D], kind: LineKind = .shinkansen
    ) -> LinePath {
        LinePath(id: id, lineID: id, color: .white, coordinates: track, kind: kind)
    }
}
