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

    @Test func theMarkedStationIsTheOneOnTheSheetWithItsLines() async throws {
        let model = MapSelectionModel(store: try StationLibrary.bundled())
        #expect(model.marked == nil)
        await model.start(near: Self.kyotoCentre)
        let marked = try #require(model.marked)
        #expect(marked.id == "Q801046")
        #expect(marked.hub(at: "Q801046")?.lines.count == 5)
        #expect(marked.hub(at: "Q283196") == nil)
        #expect(marked.coordinate == model.selection?.detail.summary.coordinate)
        await model.pick("Q283196")
        #expect(model.marked?.id == "Q283196")
        await model.start(near: Self.kyotoCentre)
        #expect(model.marked?.id == "Q283196")
    }

    @Test func aLineRunByTwoOperatorsIsNamedOnce() async throws {
        let inotani = try #require(try await StationLibrary.bundled().station(id: "Q5357888"))
        #expect(inotani.lines.map(\.line.name.japanese) == ["高山本線", "高山本線"])
        #expect(SelectedStation(inotani).lines.map(\.name.japanese) == ["高山本線"])
    }

    @Test func theSheetKnowsWhetherAStationHasPlacesNearby() async throws {
        let model = MapSelectionModel(store: try StationLibrary.bundled())
        await model.pick("Q801046")
        #expect(model.selection?.hasPlaces == true)
        await model.pick("Q7813757")
        #expect(model.selection?.hasPlaces == false)
        let empty = MapSelectionModel(store: FakeStationStore(town: nil))
        await empty.pick("Q801046")
        #expect(empty.selection?.hasPlaces == false)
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
        var routes: [Route] = []
        let sheet = MapStationSheet(selection: StationSample.nearby) { routes.append($0) }
        sheet.open()
        sheet.openNearby()
        #expect(routes == [.station("Q801046"), .nearby("Q801046")])
        var opened: [String] = []
        let record = StationRecord(id: "Q1", title: "A", latitude: 35, longitude: 135)
        StationMapMarker(station: record, hub: nil) { opened.append($0) }.select()
        #expect(opened == ["Q1"])
    }

    @Test func homeShowsTheMapWithItsSheet() async throws {
        let library = try StationLibrary.bundled()
        let map = StationMapModel.bundled()
        let content = try Host.show(HostedScreenTests.screen(ContentView(), store: library))
        try await Host.settle()
        content.isHidden = true
        let window = try Host.show(MapHomeView(map: map, store: library) { _ in })
        for _ in 0..<40 where map.status == .loading {
            try await Host.settle()
        }
        try await Host.settle()
        #expect(!map.stations.isEmpty)
        window.isHidden = true
    }

    @Test func aSecondRowOfLinesKeepsTheirOrder() {
        #expect(StationSheetLines.halves(of: RailLine.kyotoStation).map(\.count) == [3, 2])
        #expect(StationSheetLines.halves(of: RailLine.kyotoStation).flatMap(\.self) == RailLine.kyotoStation)
        #expect(StationSheetLines.halves(of: [.nara]) == [[.nara]])
    }

    @Test(arguments: [
        "Q801046", "Q283196", "Q801692", "Q801551", "Q801293", "Q385879", "Q701753", "Q801442", "Q4981057", "Q801505",
        "Q3660507",
    ])
    func theSheetKeepsToTheHeightTheMapLeavesFree(id: String) async throws {
        let detail = try #require(try await StationLibrary.bundled().station(id: id))
        let selection = MapSelection(detail: detail, fact: nil, hasPlaces: true)
        for language in ["ja_JP", "en_US"] {
            let locale = Locale(identifier: language)
            let sheet = MapStationSheet(selection: selection, isNearest: true, trip: StationSample.trip) { _ in }
            #expect(Self.height(sheet, locale) <= Self.height(StationSheetReserve { _ in }, locale), "\(language)")
        }
    }

    static func height(_ view: some View, _ locale: Locale) -> CGFloat {
        let host = UIHostingController(rootView: view.environment(\.locale, locale))
        host.safeAreaRegions = []
        return host.sizeThatFits(in: CGSize(width: 393, height: 852)).height
    }

    @Test func sheetsRender() async throws {
        let window = try Host.show(
            VStack {
                MapStationSheet(
                    selection: StationSample.nearby, isNearest: true, trip: StationSample.trip
                ) { _ in }
                MapStationSheet(selection: StationSample.nearby, trip: StationSample.trip) { _ in }
                    .dynamicTypeSize(.accessibility3)
                MapStationSheet(selection: MapSelection(detail: StationScreenTests.bare, fact: nil)) { _ in }
                if let fact = StationSample.selection.fact {
                    MapAreaSheet(fact: fact, onClose: {})
                }
                AreaChip(town: StationSample.town.name, isOn: true) {}
                StationMapMarker(
                    station: StationRecord(id: "a", title: "A", latitude: 35, longitude: 135),
                    hub: StationSample.hub(lines: 1)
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
    var placesDelay = Duration.zero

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

    func mapPlaces(_ layer: PinLayer, in area: StationArea, limit: Int) async throws -> [MapPlaceRecord] {
        try await Task.sleep(for: placesDelay)
        return try await base.mapPlaces(layer, in: area, limit: limit)
    }

    func line(id: String) async throws -> LineProfile? { try await base.line(id: id) }

    func search(_ query: String) async throws -> SearchResults { try await base.search(query) }

    func nearestStations(to coordinate: Coordinate, limit: Int) async throws -> [NearbyStation] {
        try await base.nearestStations(to: coordinate, limit: limit)
    }
}
