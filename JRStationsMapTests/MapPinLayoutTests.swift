import CoreGraphics
import Testing

@testable import JRStationsMap

struct MapPinLayoutTests {
    static func record(_ id: String, across: Double, down: Double = 100) -> MapPlaceRecord {
        MapPlaceRecord(
            id: id, category: "temple", name: LocalizedText(japanese: id, english: id),
            coordinate: Coordinate(latitude: down, longitude: across), isLandmark: false, walkMinutes: 5
        )
    }

    static func flat(_ coordinate: Coordinate) -> CGPoint? {
        CGPoint(x: coordinate.longitude, y: coordinate.latitude)
    }

    static func ids(_ stations: [CGPoint], _ places: [MapPlaceRecord]) -> [String] {
        MapPinLayout(stations: stations).fitting(places, project: flat).map(\.id)
    }

    @Test(arguments: [
        (CGPoint(x: 100, y: 80), false),
        (CGPoint(x: 100, y: 100), false),
        (CGPoint(x: 130, y: 100), false),
        (CGPoint(x: 136, y: 100), true),
        (CGPoint(x: 100, y: 114), true),
        (CGPoint(x: 100, y: 30), false),
        (CGPoint(x: 100, y: 18), true),
        (CGPoint(x: 150, y: 45), false),
        (CGPoint(x: 168, y: 45), true),
    ])
    func aPinNeverCoversAStationOrItsName(station: CGPoint, fits: Bool) {
        #expect(Self.ids([station], [Self.record("a", across: 100)]) == (fits ? ["a"] : []))
    }

    @Test(arguments: [
        (false, 164.0, true), (true, 164, false), (true, 184, true), (true, 30, true), (false, 30, false),
    ])
    func onlyTheSideWithTheNameIsKeptFree(labelIsAbove: Bool, down: Double, fits: Bool) {
        let layout = MapPinLayout(stations: [], hub: CGPoint(x: 100, y: down), labelIsAbove: labelIsAbove)
        let chosen = layout.fitting([Self.record("a", across: 100)], project: Self.flat)
        #expect(chosen.count == (fits ? 1 : 0))
    }

    @Test(arguments: [
        (CGPoint(x: 150, y: 100), false),
        (CGPoint(x: 153, y: 100), true),
        (CGPoint(x: 100, y: 162), false),
        (CGPoint(x: 100, y: 164), true),
        (CGPoint(x: 100, y: 8), false),
        (CGPoint(x: 100, y: 5), true),
    ])
    func aPinStaysClearOfTheSelectedStation(hub: CGPoint, fits: Bool) {
        let layout = MapPinLayout(stations: [], hub: hub)
        let chosen = layout.fitting([Self.record("a", across: 100)], project: Self.flat)
        #expect(chosen.count == (fits ? 1 : 0))
    }

    @Test func aPinStaysClearOfARaisedName() {
        let label = CGRect(x: 110, y: 60, width: 76, height: 26)
        let layout = MapPinLayout(stations: [], raisedLabel: label)
        let places = [Self.record("under", across: 100), Self.record("away", across: 60)]
        #expect(layout.fitting(places, project: Self.flat).map(\.id) == ["away"])
    }

    @Test(arguments: [
        (["right", "left", "far"], ["right", "far"]),
        (["left", "right"], ["left"]),
        (["far", "left"], ["far", "left"]),
    ])
    func placesLeaveOneSideForTheTagOfTheSelectedStation(asked: [String], shown: [String]) {
        let sides = [CGRect(x: 105, y: 30, width: 76, height: 26), CGRect(x: 19, y: 30, width: 76, height: 26)]
        let spots = ["right": 150.0, "left": 50, "far": 260]
        let places = asked.map { Self.record($0, across: spots[$0] ?? 0, down: 60) }
        let layout = MapPinLayout(stations: [], tagSides: sides)
        #expect(layout.fitting(places, project: Self.flat).map(\.id) == shown)
    }

    @Test func theFirstPlaceKeepsTheSpotAndCrowdedOnesWait() {
        let places = [
            Self.record("first", across: 100),
            Self.record("behind", across: 120, down: 110),
            Self.record("beside", across: 145),
        ]
        #expect(Self.ids([], places) == ["first", "beside"])
    }

    @Test func aMapNeverShowsMoreThanTheLimit() {
        let places = (0..<60).map { Self.record("\($0)", across: Double($0) * 50) }
        #expect(Self.ids([], places) == (0..<MapPinLayout.limit).map(String.init))
    }

    @Test func placesOutsideTheProjectionAreSkipped() {
        let chosen = MapPinLayout(stations: []).fitting([Self.record("a", across: 1, down: 1)]) { _ in nil }
        #expect(chosen.isEmpty)
    }

    @Test(arguments: [
        (["a", "b", "c"], ["1"], ["a", "1", "b", "c"]),
        (["a"], ["1", "2"], ["a", "1", "2"]),
        ([], ["1"], ["1"]),
    ])
    func layersTakeTurns(first: [String], second: [String], all: [String]) {
        #expect(MapPinLayout.alternating(first, second) == all)
    }

    @Test(arguments: [
        (CGPoint(x: 180, y: 300), CGPoint(x: 180, y: 250), CGFloat.zero, CalloutPlacement.abovePin),
        (CGPoint(x: 20, y: 300), CGPoint(x: 130, y: 250), -94, .abovePin),
        (CGPoint(x: 340, y: 300), CGPoint(x: 230, y: 250), 94, .abovePin),
        (CGPoint(x: 150, y: 60), CGPoint(x: 150, y: 64), .zero, .belowPin),
    ])
    func theCalloutStaysOnTheMapAndPointsAtItsPin(
        tip: CGPoint, edge: CGPoint, tail: CGFloat, placement: CalloutPlacement
    ) {
        let spot = CalloutSpot(tip: tip, in: CGSize(width: 360, height: 500))
        #expect(spot?.edge == edge)
        #expect(spot?.tailOffset == tail)
        #expect(spot?.placement == placement)
    }

    @Test func aPinOffTheMapHasNoCallout() {
        #expect(CalloutSpot(tip: CGPoint(x: -4, y: 100), in: CGSize(width: 360, height: 500)) == nil)
    }
}
