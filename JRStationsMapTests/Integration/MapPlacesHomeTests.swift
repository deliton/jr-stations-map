import CoreGraphics
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapPlacesHomeTests {
    @Test func stationsShownDuringALoadStayFreeOfPins() async throws {
        let store = SlowStationStore(base: try StationLibrary.bundled(), slowID: "", placesDelay: .milliseconds(300))
        let model = MapPlacesModel(store: store)
        let around = Box<[Coordinate]>([])
        let load = Task {
            let project = MapPlacesTests.projection(MapPlacesTests.wide)
            await model.show(MapPlacesTests.wide, around: { around.value }, project: project)
        }
        try await Task.sleep(for: .milliseconds(100))
        #expect(model.pins.isEmpty)
        around.value = try MapPlacesTests.stations(in: MapPlacesTests.wide)
        await load.value
        let project = MapPlacesTests.projection(MapPlacesTests.wide)
        let boxes = model.pins.compactMap { project($0.coordinate) }.map(MapPinLayout.box)
        #expect(!boxes.isEmpty)
        for dot in around.value.compactMap(project) {
            #expect(!boxes.contains { $0.contains(dot) })
        }
    }

    @Test func aTapOnTheMapChoosesTheStationOrThePlaceUnderIt() async throws {
        let picker = MapSelectionModel(store: try StationLibrary.bundled())
        let map = StationMapModel.bundled()
        map.show(StationMapDefaults.start)
        let project = MapPlacesTests.projection(MapPlacesTests.wide)
        let around = map.stations.map { Coordinate($0.coordinate) }
        await picker.places.show(MapPlacesTests.wide, around: { around }, project: project)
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
