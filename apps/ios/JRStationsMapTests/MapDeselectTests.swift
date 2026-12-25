import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapDeselectTests {
    @Test func aDeselectedStationStaysOffUntilATapOrThePosition() async throws {
        let model = MapSelectionModel(store: try StationLibrary.bundled())
        await model.start(near: MapHomeTests.kyotoCentre)
        model.showsArea = true
        model.deselect()
        #expect(model.selection == nil)
        #expect(model.selectedID == nil)
        #expect(model.marked == nil)
        #expect(!model.showsArea)
        await model.start(near: MapHomeTests.tokyoCentre)
        #expect(model.selection == nil)
        await model.pick("Q283196")
        #expect(model.selection?.detail.id == "Q283196")
        model.deselect()
        await model.arrive(at: "Q801655")
        #expect(model.selection?.detail.id == "Q801655")
    }

    @Test func aStationStillLoadingDoesNotComeBackAfterADeselect() async throws {
        let model = MapSelectionModel(store: SlowStationStore(base: try StationLibrary.bundled(), slowID: "Q283196"))
        await model.start(near: MapHomeTests.kyotoCentre)
        let tap = Task { await model.pick("Q283196") }
        try await Task.sleep(for: .milliseconds(100))
        model.deselect()
        await tap.value
        #expect(model.selection == nil)
        #expect(model.selectedID == nil)
    }

    @Test func everyDismissedSheetIsFollowedByANewOne() async throws {
        let model = MapSelectionModel(store: nil)
        model.closeArea()
        #expect(model.dismissals == 0)
        model.toggleArea()
        model.closeArea()
        #expect(model.dismissals == 1)
        model.deselect()
        #expect(model.dismissals == 2)
    }
}
