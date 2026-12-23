import CoreGraphics
import Foundation
import Testing

@testable import JRStationsMap

struct ExploreMapPlanTests {
    static let station = Coordinate(latitude: 35, longitude: 135)
    static let frame = ExploreMapFrame(width: 393, topInset: 59)

    static func place(_ id: String, east: Double, north: Double, stops: Int? = nil) -> PlaceSummary {
        let scale = MapScale(origin: station, metersPerPoint: 1)
        return PlaceSummary(
            id: id, category: "temple", name: LocalizedText(japanese: id, english: id),
            coordinate: scale.coordinate(at: CGSize(width: east, height: -north)), meters: 0, walkMinutes: 0,
            stops: stops
        )
    }

    static func plan(_ places: [PlaceSummary]) -> ExploreMapPlan {
        ExploreMapPlan(station: station, places: places, frame: frame)
    }

    @Test func aScaleGoesFromMetresToPointsAndBack() {
        let scale = MapScale(origin: Self.station, metersPerPoint: 4)
        let place = scale.coordinate(at: CGSize(width: 100, height: -50))
        #expect(abs(place.meters(to: Self.station) - hypot(400, 200)) < 3)
        let offset = scale.offset(of: place)
        #expect(abs(offset.width - 100) < 0.001 && abs(offset.height + 50) < 0.001)
    }

    @Test func theRegionPutsTheStationWhereTheDesignHasIt() {
        let plan = Self.plan([])
        let region = plan.region
        let top = region.center.latitude + region.span.latitudeDelta / 2
        let share = (top - Self.station.latitude) / region.span.latitudeDelta
        #expect(abs(share - Self.frame.station.y / Self.frame.size.height) < 0.0001)
        #expect(abs(region.center.longitude - Self.station.longitude) < 0.000001)
        #expect(plan.scale.metersPerPoint == ExploreMapPlan.alone)
    }

    @Test func theZoomIsTheClosestOneThatShowsTheMostPlaces() {
        let near = Self.place("near", east: 300, north: -60)
        #expect(Self.plan([near]).scale.metersPerPoint == 2)
        let both = Self.plan([near, Self.place("west", east: -900, north: 0)])
        #expect(both.places.map(\.id) == ["near", "west"])
        #expect((5...6).contains(both.scale.metersPerPoint))
    }

    @Test func aStationWhosePlacesAreAllFarZoomsOutToShowOne() {
        let plan = Self.plan([Self.place("far", east: -100, north: 1_100)])
        #expect(plan.places.map(\.id) == ["far"])
        #expect(ExploreMapPlan.far.contains(plan.scale.metersPerPoint))
    }

    @Test(arguments: [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5, 5.5, 6])
    func aLongWalkStillFitsOnTheMap(angle: Double) {
        let plan = Self.plan([Self.place("walk", east: cos(angle) * 2_990, north: sin(angle) * 2_990)])
        #expect(plan.places.map(\.id) == ["walk"])
    }

    @Test func pinsNeverCoverTheStationTheButtonsOrEachOther() {
        let places = (0..<40).map { index in
            let angle = Double(index) * 0.7
            return Self.place("\(index)", east: cos(angle) * 60 * Double(index), north: sin(angle) * 40 * Double(index))
        }
        let plan = Self.plan(places)
        let boxes = plan.places.map { plan.frame.pin(at: plan.scale.offset(of: $0.coordinate)) }
        #expect(plan.places.count == ExploreMapPlan.goal)
        for (index, box) in boxes.enumerated() {
            #expect(plan.frame.pinArea.contains(box))
            #expect(!(plan.frame.occupied + boxes.prefix(index)).contains(where: box.intersects))
        }
    }

    @Test func pinsMakeRoomForAButtonThatGrowsWithLargeText() {
        let regular = Self.frame.occupied[1]
        let large = ExploreMapFrame(width: 393, topInset: 59, openMapWidth: 190).occupied[1]
        #expect(regular.width == ExploreMapFrame.openMapWidth)
        #expect(large.width == 190)
        #expect(large.maxX == regular.maxX)
    }

    @Test func placesReachedByTrainStayOffTheMap() {
        #expect(Self.plan([Self.place("ride", east: 200, north: -100, stops: 2)]).places.isEmpty)
    }

    @Test func aTrackIsCutToTheAreaAroundTheStation() {
        let scale = MapScale(origin: Self.station, metersPerPoint: 1)
        let line = [-30_000.0, -12_000, -1_000, 1_000, 12_000, 30_000].map {
            scale.coordinate(at: CGSize(width: $0, height: 0))
        }
        let runs = StationTracks.clipped(line, around: Self.station)
        #expect(runs == [Array(line[1...4])])
        let away = line.map { Coordinate(latitude: $0.latitude + 1, longitude: $0.longitude) }
        #expect(StationTracks.clipped(away, around: Self.station).isEmpty)
        #expect(StationTracks.clipped(line + line.reversed().dropFirst(), around: Self.station).count == 2)
    }
}
