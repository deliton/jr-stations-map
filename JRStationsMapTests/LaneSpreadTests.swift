import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

struct LaneSpreadTests {
    static let degree = TraceGeometry.metersPerDegree

    static func track(_ metres: [(east: Double, north: Double)]) -> [CLLocationCoordinate2D] {
        metres.map { CLLocationCoordinate2D(latitude: $0.north / degree, longitude: $0.east / degree) }
    }

    static func metres(_ track: [CLLocationCoordinate2D]) -> [SIMD2<Double>] {
        track.map { SIMD2($0.longitude, $0.latitude) * degree }
    }

    @Test func marksComeFromTheirText() {
        #expect(LaneMark.parse("0:0.5 12:-1") == [LaneMark(start: 0, lane: 0.5), LaneMark(start: 12, lane: -1)])
        #expect(LaneMark.parse(nil).isEmpty)
        #expect(LaneMark.parse("0 a:b 3:x").isEmpty)
    }

    @Test func aPositiveLaneRunsOnTheRightOfTheTrack() {
        let moved = Self.metres(
            LaneSpread(spacing: 10).apply(Self.track([(0, 0), (1000, 0)]), lanes: [LaneMark(start: 0, lane: 0.5)])
        )
        #expect(moved.count == 2)
        #expect(moved.allSatisfy { abs($0.y + 5) < 0.01 })
    }

    @Test func theDistanceToTheTrackHoldsAroundABend() {
        let track = Self.track([(0, 0), (500, 0), (500, 500)])
        let moved = Self.metres(LaneSpread(spacing: 20).apply(track, lanes: [LaneMark(start: 0, lane: -1)]))
        #expect(moved.count == 3)
        #expect(abs(moved[1].x - 480) < 0.1)
        #expect(abs(moved[1].y - 20) < 0.1)
    }

    @Test func aLaneChangeIsSpreadOverADistanceAndEndsWhereItShould() {
        let track = Self.track([(0, 0), (1000, 0), (2000, 0)])
        let lanes = [LaneMark(start: 0, lane: 0), LaneMark(start: 1, lane: 1)]
        let moved = Self.metres(LaneSpread(spacing: 10).apply(track, lanes: lanes))
        #expect(moved.map { $0.x.rounded() } == [0, 900, 1000, 1100, 2000])
        let shifts = moved.map { ($0.y * 10).rounded() / 10 }
        #expect(shifts == [0, 0, -5, -10, -10])
    }

    @Test func aShortStretchKeepsItsLaneInTheMiddle() {
        let track = Self.track([(0, 0), (1000, 0), (1100, 0), (2000, 0)])
        let lanes = [LaneMark(start: 0, lane: 0), LaneMark(start: 1, lane: 1), LaneMark(start: 2, lane: 0)]
        let moved = Self.metres(LaneSpread(spacing: 10).apply(track, lanes: lanes))
        #expect(moved.contains { abs($0.x - 1050) < 1 && abs($0.y + 10) < 0.1 })
    }

    @Test func aTrackWithoutLanesOrWithOnePointStays() {
        let track = Self.track([(0, 0), (1000, 0)])
        #expect(LaneSpread(spacing: 10).apply(track, lanes: []).count == 2)
        #expect(LaneSpread(spacing: 10).apply([track[0]], lanes: [LaneMark(start: 0, lane: 1)]).count == 1)
        let path = LinePath(id: "a", lineID: "a", color: .blue, coordinates: track)
        #expect(path.spread(LaneSpread(spacing: 10)).id == "a")
    }

    @Test func linesOnOneTrackAreDrawnApart() {
        let track = Self.track([(0, 0), (1000, 0)])
        let drawn = [-0.5, 0.5].map { lane in
            LinePath(
                id: "\(lane)", lineID: "a", color: .blue, coordinates: track, lanes: [LaneMark(start: 0, lane: lane)]
            ).spread(LaneSpread(spacing: 10))
        }
        #expect(Set(drawn.map(\.id)).isDisjoint(with: ["-0.5", "0.5"]))
        let sides = drawn.map { Self.metres($0.coordinates).map(\.y) }
        #expect(sides[0].allSatisfy { abs($0 - 5) < 0.01 })
        #expect(sides[1].allSatisfy { abs($0 + 5) < 0.01 })
    }

    @Test func spacingHoldsUntilTheZoomHasReallyChanged() {
        let region = { (span: Double) in
            MKCoordinateRegion(
                center: StationMapDefaults.start.center,
                span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
            )
        }
        let first = LaneSpread(spacing: 0).following(region(0.02), width: 400)
        #expect(first == LaneSpread(region: region(0.02), width: 400))
        #expect(first.following(region(0.0205), width: 400) == first)
        #expect(first.following(region(0.06), width: 400) == LaneSpread(region: region(0.06), width: 400))
        #expect(first.following(region(0.06), width: 0) == first)
    }

    @Test func aRepeatedPointDoesNotBreakTheLine() {
        let track = Self.track([(0, 0), (500, 0), (500, 0), (1000, 0)])
        let moved = Self.metres(LaneSpread(spacing: 10).apply(track, lanes: [LaneMark(start: 0, lane: 1)]))
        #expect(moved.allSatisfy { abs($0.y + 10) < 0.01 })
    }

    @Test func spacingIsOneLineWidthOnScreenAndMovesInSteps() {
        let kyoto = StationMapDefaults.start.center
        let region = { (span: Double) in
            MKCoordinateRegion(center: kyoto, span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span))
        }
        for span in [0.005, 0.02, 0.026, 0.1] {
            let onScreen = span * Self.degree * cos(kyoto.latitude * .pi / 180) / 400
            let share = LaneSpread(region: region(span), width: 400).spacing / (onScreen * LaneSpread.lineWidth)
            #expect(share > 0.84 && share < 1.19)
        }
        #expect(LaneSpread(region: region(0.0200), width: 400) == LaneSpread(region: region(0.0205), width: 400))
    }
}
