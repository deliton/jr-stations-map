import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapLocatorTests {
    let library: StationLibrary
    let picker: MapSelectionModel
    let locator = MapLocator()

    init() throws {
        library = try StationLibrary.bundled()
        picker = MapSelectionModel(store: library)
    }

    @Test func theMapOpensOnTheNearestStation() async throws {
        await locator.update(LocationFixtures.nara, store: library, picker: picker)
        #expect(picker.selection?.detail.summary.name.japanese == "奈良駅")
        #expect(locator.nearest?.stationID == picker.selection?.detail.id)
        #expect(locator.nearest?.distance == .meters(40))
        let region = try #require(locator.position.region)
        #expect(abs(region.center.latitude - 34.680661) < 0.0001)
        #expect(region.span.latitudeDelta == MapFraming.closest)
        #expect(locator.notice == nil)
    }

    @Test func withoutAPositionTheMapStaysOnKyoto() async {
        await locator.update(nil, store: library, picker: picker)
        await locator.update(LocationFixtures.nara, store: nil, picker: picker)
        await locator.update(LocationFixtures.nara, store: FailingStore(), picker: picker)
        #expect(isOnKyoto)
        #expect(locator.nearest == nil)
        #expect(picker.selection == nil)
    }

    @Test(arguments: [LocationFixtures.naha, LocationFixtures.busan, LocationFixtures.saoPaulo])
    func farFromEveryStationTheMapStaysOnKyotoAndTheButtonSaysWhy(fix: UserFix) async {
        await locator.update(fix, store: library, picker: picker)
        #expect(isOnKyoto)
        #expect(locator.notice == nil)
        #expect(locator.nearest == nil)
        await locator.locate(allowed(fix), store: library, picker: picker, animation: nil)
        #expect(isOnKyoto)
        #expect(locator.notice == .far)
    }

    @Test func aStationTappedFirstKeepsTheMapWhereItIs() async {
        await picker.pick("Q801046")
        await locator.update(LocationFixtures.nara, store: library, picker: picker)
        #expect(isOnKyoto)
        #expect(picker.selectedID == "Q801046")
        await locator.update(LocationFixtures.yurakucho, store: library, picker: picker)
        #expect(isOnKyoto)
        #expect(picker.selectedID == "Q801046")
    }

    @Test func aMapMovedByHandIsNotPulledBackByABetterPosition() async throws {
        await locator.update(LocationFixtures.approximate, store: library, picker: picker)
        let rough = try #require(locator.position.region)
        let opened = try #require(picker.selectedID)
        locator.moveByHand()
        await locator.update(LocationFixtures.yurakucho, store: library, picker: picker)
        #expect(locator.position.region?.center.latitude == rough.center.latitude)
        #expect(picker.selectedID == opened)
        #expect(locator.nearest?.stationID == "Q801655")
    }

    @Test func anotherRoughPositionDoesNotMoveTheMapAgain() async throws {
        await locator.update(LocationFixtures.approximate, store: library, picker: picker)
        let opened = try #require(picker.selectedID)
        let rough = UserFix(coordinate: LocationFixtures.yurakucho.coordinate, accuracyMeters: 3000)
        await locator.update(rough, store: library, picker: picker)
        #expect(picker.selectedID == opened)
    }

    @Test func aMapMovedWhileTheButtonWaitsStaysWhereThePersonLeftIt() async {
        let source = FakeLocationSource()
        await locator.locate(LocationModel(source: source), store: library, picker: picker, animation: nil)
        locator.moveByHand()
        await locator.update(LocationFixtures.yurakucho, store: library, picker: picker)
        #expect(isOnKyoto)
        #expect(picker.selectedID == nil)
    }

    @Test func aMapMovedByHandBeforeThePositionArrivesStaysUntilTheButton() async {
        await picker.start(near: MapHomeTests.kyotoCentre)
        locator.moveByHand()
        await locator.update(LocationFixtures.yurakucho, store: library, picker: picker)
        #expect(isOnKyoto)
        #expect(picker.selectedID == "Q801046")
        await locator.locate(allowed(LocationFixtures.yurakucho), store: library, picker: picker, animation: nil)
        #expect(picker.selectedID == "Q801655")
        #expect(!isOnKyoto)
    }

    @Test func aRoughFirstPositionIsCorrectedOnceAndThenTheMapStays() async throws {
        let rough = UserFix(coordinate: Coordinate(latitude: 34.7106, longitude: 135.8104), accuracyMeters: 3000)
        await locator.update(rough, store: library, picker: picker)
        #expect(picker.selection?.detail.summary.name.japanese == "平城山駅")
        let roughRegion = try #require(locator.position.region)
        #expect(roughRegion.span.latitudeDelta > MapFraming.closest)
        await locator.update(rough, store: library, picker: picker)
        await locator.update(LocationFixtures.nara, store: library, picker: picker)
        #expect(picker.selection?.detail.summary.name.japanese == "奈良駅")
        await locator.update(LocationFixtures.yurakucho, store: library, picker: picker)
        #expect(picker.selection?.detail.summary.name.japanese == "奈良駅")
        #expect(locator.nearest?.stationID == "Q801655")
    }

    @Test func theButtonGoesBackToThePerson() async throws {
        let location = allowed(LocationFixtures.yurakucho)
        await picker.pick("Q801046")
        await locator.locate(location, store: library, picker: picker, animation: .default)
        #expect(!picker.isTapped)
        #expect(picker.selection?.detail.id == "Q801655")
        let region = try #require(locator.position.region)
        #expect(abs(region.center.latitude - LocationFixtures.yurakucho.coordinate.latitude) < 0.0001)
    }

    @Test func withThePermissionOffTheButtonPointsToSettings() async {
        let source = FakeLocationSource(.denied)
        await locator.locate(LocationModel(source: source), store: library, picker: picker, animation: nil)
        #expect(locator.notice == .off)
        #expect(source.asks == 0)
        #expect(isOnKyoto)
    }

    @Test func theButtonAsksFirstAndMovesWhenThePositionArrives() async {
        let source = FakeLocationSource()
        await locator.locate(LocationModel(source: source), store: library, picker: picker, animation: nil)
        #expect(source.asks == 1)
        #expect(isOnKyoto)
        await locator.update(LocationFixtures.yurakucho, store: library, picker: picker)
        #expect(picker.selection?.detail.id == "Q801655")
        locator.fail()
        #expect(locator.notice == nil)
    }

    @Test func aFailureIsOnlyShownToSomeoneWaiting() async {
        locator.fail()
        #expect(locator.notice == nil)
        let location = LocationModel(source: FakeLocationSource(.allowed))
        await locator.locate(location, store: library, picker: picker, animation: nil)
        locator.fail()
        #expect(locator.notice == .unknown)
    }

    @Test func theFrameHoldsBothPointsAndTheUncertainty() {
        let person = Coordinate(latitude: 35.5, longitude: 135)
        let station = Coordinate(latitude: 35, longitude: 135.1)
        let region = MapFraming.region(around: person, showing: station, accuracy: 0)
        #expect(region.span.latitudeDelta / 2 > 0.5)
        #expect(region.span.longitudeDelta / 2 > 0.1)
        let rough = MapFraming.region(around: person, showing: person, accuracy: 11_132)
        #expect(rough.span.latitudeDelta / 2 > 0.1)
    }

    @Test func theHomeOpensOnTheNearestStationAndItsButtonAsks() async throws {
        let source = FakeLocationSource(.allowed)
        let location = LocationModel(source: source)
        let map = StationMapModel.bundled()
        let view = MapHomeView(map: map, store: library, location: location, picker: picker, openStation: { _ in })
        let window = try Host.show(view)
        #expect(source.starts == 1)
        source.onEvent?(.fix(LocationFixtures.nara))
        for _ in 0..<20 where picker.selection?.detail.summary.name.japanese != "奈良駅" {
            try await Host.settle()
        }
        try await Host.settle()
        #expect(picker.selection?.detail.summary.name.japanese == "奈良駅")
        source.onEvent?(.failure)
        try await Host.settle()
        window.isHidden = true
        view.disappear()
        #expect(source.stops >= 1)

        let undecided = FakeLocationSource()
        let asking = LocationModel(source: undecided)
        MapHomeView(map: map, store: library, location: asking, openStation: { _ in }).locate()
        try await Host.settle()
        #expect(undecided.asks == 1)
        MapHomeView(map: map, store: library, openStation: { _ in }).locate()
    }

    private var isOnKyoto: Bool {
        locator.position.region?.center.latitude == StationMapDefaults.start.center.latitude
    }

    private func allowed(_ fix: UserFix) -> LocationModel {
        let source = FakeLocationSource(.allowed)
        let model = LocationModel(source: source)
        source.onEvent?(.fix(fix))
        return model
    }
}
