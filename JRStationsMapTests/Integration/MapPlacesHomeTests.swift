import CoreGraphics
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapPlacesHomeTests {
    @Test func aLoadLeavesThePinsForTheViewToPlace() async throws {
        let model = MapPlacesModel(store: try StationLibrary.bundled())
        await model.load(MapPlacesTests.close)
        #expect(model.loads == 1)
        #expect(model.pins.isEmpty)
        model.arrange(around: [], project: MapPlacesTests.projection(MapPlacesTests.close))
        #expect(!model.pins.isEmpty)
    }

    @Test func onlyTheNewestLoadCounts() async throws {
        let store = SlowStationStore(base: try StationLibrary.bundled(), slowID: "", placesDelay: .milliseconds(300))
        let model = MapPlacesModel(store: store)
        let first = Task { await model.load(MapPlacesTests.close) }
        try await Task.sleep(for: .milliseconds(100))
        await model.load(nil)
        await first.value
        #expect(model.loads == 1)
        model.arrange(around: [], project: MapPlacesTests.projection(MapPlacesTests.close))
        #expect(model.pins.isEmpty)
    }

    @Test func aTapOnTheMapChoosesTheStationOrThePlaceUnderIt() async throws {
        let picker = MapSelectionModel(store: try StationLibrary.bundled())
        let map = StationMapModel.bundled()
        map.show(StationMapDefaults.start)
        let project = MapPlacesTests.projection(MapPlacesTests.wide)
        let around = map.stations.map { Coordinate($0.coordinate) }
        await picker.places.show(MapPlacesTests.wide, around: around, project: project)
        let home = MapHomeView(map: map, store: nil, picker: picker) { _ in }
        let pin = try #require(picker.places.pins.first)
        let tip = try #require(project(pin.coordinate))
        let onPin = home.target(at: CGPoint(x: tip.x, y: tip.y - 23), project: project)
        #expect(onPin == .place(pin.id))
        home.choose(onPin, project: project)
        #expect(picker.places.selected == pin)
        home.choose(nil, project: project)
        #expect(picker.places.selected == pin)
        let kyoto = try #require(map.stations.first { $0.id == "Q801046" })
        let dot = try #require(project(Coordinate(kyoto.coordinate)))
        let onStation = home.target(at: dot, project: project)
        #expect(onStation == .station("Q801046"))
        home.choose(onStation, project: project)
        #expect(picker.places.selected == nil)
        #expect(home.target(at: CGPoint(x: -100, y: -100), project: project) == nil)
    }
}
