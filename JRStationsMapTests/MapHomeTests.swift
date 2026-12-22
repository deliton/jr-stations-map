import Foundation
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapHomeTests {
    static let kyotoCentre = Coordinate(latitude: 34.9858, longitude: 135.7588)
    static let tokyoCentre = Coordinate(latitude: 35.6812, longitude: 139.7671)

    @Test func theFirstStationIsTheOneNearestTheMapCentre() async throws {
        let model = MapSelectionModel(store: try StationLibrary.bundled())
        await model.start(near: Self.kyotoCentre)
        #expect(model.selection?.detail.summary.name.japanese == "京都駅")
        #expect(model.selection?.fact != nil)
        #expect(model.selectedID == "Q801046")
        #expect(!model.isTapped)
    }

    @Test func movingTheMapNeverSelectsAnotherStation() async throws {
        let model = MapSelectionModel(store: try StationLibrary.bundled())
        await model.start(near: Self.kyotoCentre)
        let opened = model.selection
        for center in [Self.tokyoCentre, Self.kyotoCentre, Self.tokyoCentre] {
            await model.start(near: center)
            #expect(model.selection == opened)
            #expect(model.selectedID == "Q801046")
        }
    }

    @Test func onlyATapOrThePositionReplacesTheSelection() async throws {
        let model = MapSelectionModel(store: nil)
        model.attach(try StationLibrary.bundled())
        model.attach(nil)
        await model.pick("Q801046")
        await model.start(near: Self.tokyoCentre)
        #expect(model.selection?.detail.id == "Q801046")
        await model.pick("Q801046")
        #expect(model.selectedID == "Q801046")
        await model.pick("Q283196")
        #expect(model.selection?.detail.id == "Q283196")
        #expect(model.isTapped)
        await model.arrive(at: "Q801655")
        #expect(!model.isTapped)
        await model.start(near: Self.tokyoCentre)
        #expect(model.selection?.detail.id == "Q801655")
    }

    @Test func withoutDataNothingIsSelected() async {
        let model = MapSelectionModel(store: nil)
        await model.start(near: Self.kyotoCentre)
        await model.pick("Q801046")
        #expect(model.selection == nil)
        #expect(model.selectedID == nil)
    }

    @Test func aStationWithoutATownFactClosesTheAreaSheet() async {
        let model = MapSelectionModel(store: FakeStationStore(town: nil))
        model.showsArea = true
        await model.pick("Q801046")
        #expect(model.selection?.fact == nil)
        #expect(!model.showsArea)
    }

    @Test func aTappedStationIsSelectedWhileItLoads() async throws {
        let model = MapSelectionModel(store: SlowStationStore(base: try StationLibrary.bundled(), slowID: "Q283196"))
        let tap = Task { await model.pick("Q283196") }
        try await Task.sleep(for: .milliseconds(100))
        #expect(model.selectedID == "Q283196")
        await tap.value
        #expect(model.selection?.detail.id == "Q283196")
    }

    @Test func theFirstStationStillLoadingDoesNotReplaceATappedOne() async throws {
        let model = MapSelectionModel(store: SlowStationStore(base: try StationLibrary.bundled(), slowID: "Q801046"))
        let opening = Task { await model.start(near: Self.kyotoCentre) }
        try await Task.sleep(for: .milliseconds(100))
        await model.pick("Q283196")
        await opening.value
        #expect(model.selectedID == "Q283196")
        #expect(model.selection?.detail.id == "Q283196")
    }

    @Test func mapCallbacksDriveTheSelection() async throws {
        let model = MapSelectionModel(store: try StationLibrary.bundled())
        model.settle(Self.kyotoCentre)
        for _ in 0..<20 where model.selection == nil {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(model.selectedID == "Q801046")
        model.select("Q283196")
        for _ in 0..<20 where model.selectedID != "Q283196" {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(model.selectedID == "Q283196")
        model.toggleArea()
        #expect(model.showsArea)
        model.closeArea()
        #expect(!model.showsArea)
    }

    @Test func aTapOnTheMapChoosesTheStationUnderItAndNothingElsewhere() async throws {
        let library = try StationLibrary.bundled()
        let picker = MapSelectionModel(store: library)
        let map = StationMapModel.bundled()
        map.show(StationMapDefaults.start)
        let kyoto = try #require(map.stations.first { $0.id == "Q801046" })
        let home = MapHomeView(map: map, store: library, picker: picker) { _ in }
        let project = { (place: Coordinate) -> CGPoint? in
            place == Coordinate(kyoto.coordinate) ? CGPoint(x: 200, y: 400) : nil
        }
        home.choose(at: CGPoint(x: 260, y: 400), project: project)
        try await Task.sleep(for: .milliseconds(200))
        #expect(picker.selectedID == nil)
        home.choose(at: CGPoint(x: 210, y: 395), project: project)
        for _ in 0..<20 where picker.selection == nil {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(picker.selection?.detail.id == "Q801046")
        #expect(picker.isTapped)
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
                MapStationSheet(
                    selection: StationSample.selection,
                    nearest: NearestStationLabel(stationID: StationSample.kyoto.id, distance: .meters(420))
                ) { _ in }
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

struct SlowStationStore: StationStore {
    let base: any StationStore
    let slowID: String

    func dataset() async throws -> DatasetInfo { try await base.dataset() }

    func station(id: String) async throws -> StationDetail? {
        if id == slowID {
            try await Task.sleep(for: .milliseconds(600))
        }
        return try await base.station(id: id)
    }

    func history(stationID: String) async throws -> StationHistory { try await base.history(stationID: stationID) }

    func places(near stationID: String) async throws -> [PlaceSummary] { try await base.places(near: stationID) }

    func place(id: String) async throws -> PlaceDetail? { try await base.place(id: id) }

    func line(id: String) async throws -> LineProfile? { try await base.line(id: id) }

    func search(_ query: String) async throws -> SearchResults { try await base.search(query) }

    func nearestStations(to coordinate: Coordinate, limit: Int) async throws -> [NearbyStation] {
        try await base.nearestStations(to: coordinate, limit: limit)
    }
}
