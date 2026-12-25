import CoreGraphics
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapPlacesHomeTests {
    @Test func pinsWaitForAnArrangementAndKeepTheCalloutWhereTheMapPutIt() async throws {
        let model = MapPlacesModel(store: try StationLibrary.bundled())
        await model.load(MapPlacesTests.close)
        #expect(model.pins.isEmpty)
        model.arrange(around: [], project: MapPlacesTests.projection(MapPlacesTests.close))
        let pin = try #require(model.pins.first)
        let tip = CGPoint(x: 196, y: 400)
        model.toggle(pin.id) { _ in tip }
        model.arrange(around: [], project: MapPlacesTests.projection(MapPlacesTests.close))
        #expect(model.selected == pin)
        #expect(model.calloutTip == tip)
    }

    @Test func onlyTheNewestLoadCounts() async throws {
        let store = SlowStationStore(base: try StationLibrary.bundled(), slowID: "", placesDelay: .milliseconds(300))
        let model = MapPlacesModel(store: store)
        let first = Task { await model.load(MapPlacesTests.close) }
        try await Task.sleep(for: .milliseconds(100))
        await model.load(nil)
        await first.value
        model.arrange(around: [], project: MapPlacesTests.projection(MapPlacesTests.close))
        #expect(model.pins.isEmpty)
    }
}
