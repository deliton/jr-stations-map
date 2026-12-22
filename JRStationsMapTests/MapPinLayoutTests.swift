import SwiftUI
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

    @MainActor
    @Test func aPinTakesTheSpaceOfItsDrawing() {
        for size in [MapPinSize.large, .small] {
            let pin = UIHostingController(rootView: MapPin(place: .toji, size: size))
            let drawing = UIHostingController(rootView: MapPinDrawing(place: .toji, size: size, shadow: .pin))
            let room = CGSize(width: 200, height: 200)
            #expect(pin.sizeThatFits(in: room) == drawing.sizeThatFits(in: room))
            #expect(pin.sizeThatFits(in: room) == CGSize(width: size.diameter, height: size.height))
        }
    }

    @MainActor
    @Test func aPinLooksLikeItsDrawing() async throws {
        let pin = try await Self.pixels(of: MapPin(place: .toji, size: .large))
        let drawing = try await Self.pixels(of: MapPinDrawing(place: .toji, size: .large, shadow: .pin))
        let ground = try await Self.pixels(of: Color.clear)
        #expect(Self.farthest(pin, drawing) <= 16)
        #expect(Self.farthest(pin, ground) > 100)
    }

    @MainActor
    static func pixels(of view: some View) async throws -> [UInt8] {
        let stage = Color.white.ignoresSafeArea().overlay(alignment: .top) { view.padding(.top, 150) }
        let window = try Host.show(stage)
        try await Host.settle()
        let picture = SegmentedControlMotionTests.picture(of: window)
        window.isHidden = true
        return [UInt8](try #require(picture.cgImage?.dataProvider?.data as Data?))
    }

    static func farthest(_ first: [UInt8], _ second: [UInt8]) -> Int {
        zip(first, second).map { abs(Int($0) - Int($1)) }.max() ?? .max
    }
}
