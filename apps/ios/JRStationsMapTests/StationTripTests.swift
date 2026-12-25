import Testing

@testable import JRStationsMap

struct StationTripTests {
    static let tokyo = Coordinate(latitude: 35.681236, longitude: 139.767125)

    @Test(arguments: [(0.0, 1), (66, 1), (67, 2), (420, 7), (4000, 60), (4001, 61)])
    func theWalkCountsStreetsNotAStraightLine(meters: Double, minutes: Int) {
        #expect(StationTrip.minutes(for: meters) == minutes)
    }

    @Test func aStationCloseByHasItsDistanceAndWalk() {
        let trip = StationTrip(from: LocationFixtures.yurakucho, to: Self.tokyo)
        #expect(trip == StationTrip(distance: .meters(840), walkMinutes: 13))
    }

    @Test func aStationTooFarToWalkToHasOnlyItsDistance() throws {
        let trip = try #require(StationTrip(from: LocationFixtures.nara, to: Self.tokyo))
        #expect(trip.walkMinutes == nil)
    }

    @Test func aRoughPositionGivesNoWalkTime() throws {
        let nearby = Coordinate(latitude: 34.7103, longitude: 135.8190)
        #expect(StationTrip(from: LocationFixtures.nara, to: nearby)?.walkMinutes == 51)
        let trip = try #require(StationTrip(from: LocationFixtures.approximate, to: nearby))
        #expect(trip.walkMinutes == nil)
    }

    @Test func withoutAPositionThereIsNoTrip() {
        #expect(StationTrip(from: nil, to: Self.tokyo) == nil)
        #expect(StationTrip(from: LocationFixtures.saoPaulo, to: Self.tokyo) == nil)
    }
}
