import MapKit
import Testing

@testable import JRStationsMap

@MainActor
struct StationDensityTests {
    static func row(_ places: [Double]) -> [Coordinate] {
        places.map { Coordinate(latitude: 0, longitude: $0) }
    }

    @Test func eachStationKeepsTheDistanceToTheNearestOneThatOutranksItWhereBothShow() {
        let clearances = StationDensity.clearances(Self.row([0, 1, 2, 3, 4])).map { ($0 * 360).rounded() }
        #expect(clearances == [.infinity, 1, 2, 1, 4])
        #expect(StationDensity.clearances([]).isEmpty)
    }

    @Test func theScaleFollowsTheWidthOfTheMap() {
        let region = StationMapTests.region(span: 0.36)
        #expect(abs(StationDensity.scale(of: region, width: 400) - 400_000) < 1e-6)
    }

    @Test func theScaleIsTheSameWhicheverWayTheMapIsTurned() throws {
        let center = Coordinate(latitude: 0, longitude: 0)
        let east = StationDensity.scale(from: center, to: Coordinate(latitude: 0, longitude: 0.09), apart: 100)
        let north = StationDensity.scale(from: center, to: Coordinate(latitude: 0.09, longitude: 0), apart: 100)
        #expect(abs(try #require(east) - 400_000) < 1e-3)
        #expect(abs(try #require(north) - 400_000) < 1)
        #expect(StationDensity.scale(from: center, to: center, apart: 100) == nil)
    }

    @Test func positionsGrowEastAndSouth() {
        let tokyo = StationDensity.position(Coordinate(latitude: 35.68, longitude: 139.77))
        let osaka = StationDensity.position(Coordinate(latitude: 34.70, longitude: 135.50))
        #expect(tokyo.x > osaka.x)
        #expect(tokyo.y < osaka.y)
        #expect(StationDensity.position(Coordinate(latitude: 0, longitude: 0)) == SIMD2(0.5, 0.5))
    }

    @Test(arguments: [20, 5, 1.6, 0.8, 0.4, 0.2, 0.1])
    func noTwoStationsOnScreenAreCloserThanTheSpacing(span: Double) throws {
        let scale = StationDensity.scale(of: StationMapTests.region(span: span), width: 393)
        let ranked = try StationDatabase.bundled().stations()
        let shown = StationMapModel.spaced(ranked, at: scale)
            .map { StationDensity.position($0.place) * scale }
        #expect(!shown.isEmpty)
        let least = StationDensity.spacing * StationDensity.spacing - 1e-6
        let sorted = shown.sorted { $0.x < $1.x }
        for (index, point) in sorted.enumerated() {
            let close = sorted[(index + 1)...].prefix { $0.x - point.x < StationDensity.spacing }
            let gaps = close.map { ($0 - point) * ($0 - point) }.map { $0.x + $0.y }
            #expect(gaps.allSatisfy { $0 >= least })
        }
    }

    @Test func zoomingInOnlyAddsStations() throws {
        let ranked = try StationDatabase.bundled().stations()
        let shown = [20, 5, 1, 0.3, 0.05].map { span in
            let scale = StationDensity.scale(of: StationMapTests.region(span: span), width: 393)
            return Set(StationMapModel.spaced(ranked, at: scale).map(\.id))
        }
        for (far, near) in zip(shown, shown.dropFirst()) {
            #expect(far.isStrictSubset(of: near))
        }
    }
}
