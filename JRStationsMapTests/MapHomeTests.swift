import Foundation
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapHomeTests {
    static let kyotoCentre = Coordinate(latitude: 34.9858, longitude: 135.7588)
    static let tokyoCentre = Coordinate(latitude: 35.6812, longitude: 139.7671)

    @Test func theSheetFollowsTheStationNearestTheMapCentre() async throws {
        let model = MapSelectionModel(store: try StationLibrary.bundled())
        await model.follow(Self.kyotoCentre)
        #expect(model.selection?.detail.summary.name.japanese == "京都駅")
        #expect(model.selection?.fact != nil)
        #expect(!model.isPinned)
    }

    @Test func aTappedStationStaysUntilTappedAgain() async throws {
        let model = MapSelectionModel(store: nil)
        model.attach(try StationLibrary.bundled())
        model.attach(nil)
        await model.pick("Q801046")
        await model.follow(Self.tokyoCentre)
        #expect(model.selection?.detail.id == "Q801046")
        #expect(model.isPinned)
        await model.pick("Q801046")
        #expect(!model.isPinned)
        await model.follow(Self.tokyoCentre)
        #expect(model.selection?.detail.summary.name.japanese == "東京駅")
    }

    @Test func withoutDataNothingIsSelected() async {
        let model = MapSelectionModel(store: nil)
        await model.follow(Self.kyotoCentre)
        await model.pick("Q801046")
        #expect(model.selection == nil)
    }

    @Test func aStationWithoutATownFactClosesTheAreaSheet() async {
        let model = MapSelectionModel(store: FakeStationStore(town: nil))
        model.showsArea = true
        await model.pick("Q801046")
        #expect(model.selection?.fact == nil)
        #expect(!model.showsArea)
    }

    @Test func mapCallbacksDriveTheSelection() async throws {
        let model = MapSelectionModel(store: try StationLibrary.bundled())
        model.settle(Self.kyotoCentre)
        for _ in 0..<20 where model.selection == nil {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(model.pinnedID == nil)
        model.select("Q283196")
        for _ in 0..<20 where model.pinnedID == nil {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(model.pinnedID == "Q283196")
        model.toggleArea()
        #expect(model.showsArea)
        model.closeArea()
        #expect(!model.showsArea)
    }

    @Test func theHomeShowsTheAreaSheetWhenAsked() async throws {
        let picker = MapSelectionModel(store: try StationLibrary.bundled())
        await picker.pick("Q801046")
        picker.showsArea = true
        let shown = MapSelectionModel(store: try StationLibrary.bundled())
        await shown.pick("Q801046")
        let window = try Host.show(
            VStack {
                MapHomeView(map: StationMapModel.bundled(), store: nil, picker: picker) { _ in }
                MapHomeView(map: StationMapModel.bundled(), store: nil, picker: shown) { _ in }
            }
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test func sheetAndMarkerButtonsPassTheStation() {
        var opened: [String] = []
        MapStationSheet(selection: StationSample.selection) { opened.append($0) }.open()
        let record = StationRecord(id: "Q1", title: "A", latitude: 35, longitude: 135)
        StationMapMarker(station: record, isSelected: false) { opened.append($0) }.select()
        #expect(opened == ["Q801046", "Q1"])
    }

    @Test func homeShowsTheMapWithItsSheet() async throws {
        let library = try StationLibrary.bundled()
        let map = StationMapModel.bundled()
        let window = try Host.show(
            VStack {
                HostedScreenTests.screen(ContentView(), store: library)
                MapHomeView(map: map, store: library) { _ in }
            }
        )
        for _ in 0..<40 where map.status == .loading {
            try await Host.settle()
        }
        try await Host.settle()
        #expect(!map.stations.isEmpty)
        window.isHidden = true
    }

    @Test func sheetsRender() async throws {
        let window = try Host.show(
            VStack {
                MapStationSheet(selection: StationSample.selection) { _ in }
                MapStationSheet(selection: MapSelection(detail: StationScreenTests.bare, fact: nil)) { _ in }
                if let fact = StationSample.selection.fact {
                    MapAreaSheet(fact: fact, onClose: {})
                }
                AreaChip(town: StationSample.town.name, isOn: true) {}
                StationMapMarker(
                    station: StationRecord(id: "a", title: "A", latitude: 35, longitude: 135), isSelected: true
                ) { _ in }
            }
        )
        try await Host.settle()
        window.isHidden = true
    }
}
