import Foundation
import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct StationMapTests {
    @Test func modelWithoutDataSaysSoAndIgnoresMoves() {
        let model = StationMapModel(database: nil)
        model.show(StationMapDefaults.start)
        #expect(model.status == .missing)
        #expect(model.stations.isEmpty)
    }

    @Test func bundledModelShowsTheStationsAroundKyoto() {
        let model = StationMapModel.bundled()
        #expect(model.status == .loading)
        model.show(StationMapDefaults.start)
        #expect(model.stations.contains { $0.id == "Q801046" })
        guard case .part(let shown, let total) = model.status else {
            Issue.record("around Kyoto the map says \(model.status)")
            return
        }
        #expect(shown > 5)
        #expect(shown < total)
    }

    @Test func aCloseViewShowsEveryStation() {
        let model = StationMapModel.bundled()
        model.show(Self.region(span: 0.05))
        guard case .stations(let total) = model.status else {
            Issue.record("a close view says \(model.status)")
            return
        }
        #expect(total > 3)
    }

    @Test func zoomingOutThinsTheStationsBeforeTheGestureEnds() {
        let model = StationMapModel.bundled()
        model.show(Self.region(span: 0.2))
        let near = Set(model.stations.map(\.id))
        model.thin(Self.region(span: 0.25))
        #expect(Set(model.stations.map(\.id)) == near)
        model.thin(Self.region(span: 0.8))
        let far = Set(model.stations.map(\.id))
        #expect(!far.isEmpty)
        #expect(far.isStrictSubset(of: near))
        model.thin(Self.region(span: 0.2))
        #expect(Set(model.stations.map(\.id)) == far)
    }

    @Test func aKeptStationStaysOnTheMapHoweverFarOut() throws {
        let model = StationMapModel.bundled()
        model.show(StationDatabaseTests.japan)
        #expect(!model.stations.contains { $0.id == "Q800953" })
        let pins = model.pins(keeping: ["Q800953", "Q283196"])
        #expect(pins.count == model.stations.count + 1)
        #expect(pins.last?.id == "Q800953")
        #expect(model.pins(keeping: []).count == model.stations.count)
    }

    @Test func theShinkansenTagsNeverCrowdTheMap() throws {
        let model = StationMapModel.bundled()
        let kyoto = SelectedStation(StationSample.kyoto)
        for span in [0.2, 1, 4, 22] {
            let region = Self.region(span: span)
            model.show(region)
            let marks = model.marks(keeping: [kyoto.id], selected: kyoto)
            let tagged = marks.stations.filter { marks.tagged.contains($0.id) }
            let scale = StationDensity.scale(of: region, width: StationMapDefaults.size.width)
            #expect(tagged.contains { $0.id == kyoto.id })
            #expect(tagged.allSatisfy { $0.isShinkansenStop })
            #expect(tagged.count == marks.tags.count)
            for station in tagged {
                let others = tagged.filter { $0.id != station.id }
                #expect(StationMapModel.isClear(station, of: others, at: scale, by: 90))
            }
        }
    }

    @Test func everyMarkOnTheMapCoversTheLight() {
        let model = StationMapModel.bundled()
        model.show(Self.region(span: 0.05))
        let kyoto = SelectedStation(StationSample.kyoto)
        let place = MapPlaceSample.all[0]
        let marks = model.marks(keeping: [], selected: kyoto, places: [place], user: place.coordinate)
        #expect(marks.covers.count == marks.stations.count + 1 + marks.tags.count + 2)
        let tag = marks.tags.first { $0.place == marks.stations.first { $0.id == kyoto.id }?.place }
        #expect(tag?.box.maxY == -14 - StationHub.lift)
        #expect(tag?.placed { _ in nil } == nil)
    }

    @Test func aHubIsLinkedToItsPlatformsOnlyUpClose() throws {
        let model = StationMapModel.bundled()
        model.show(Self.region(span: 0.05))
        let kyoto = try #require(model.links(keeping: []).first { $0.id == "Q801046" })
        #expect(kyoto.link.count > 2)
        let farthest = kyoto.link.map {
            kyoto.place.meters(to: Coordinate(latitude: $0.latitude, longitude: $0.longitude))
        }
        #expect((farthest.max() ?? 0) < 100)
        model.show(Self.region(span: 0.5))
        #expect(model.links(keeping: []).isEmpty)
    }

    @Test func linksLeaveWithTheirPinsWhileZoomingOut() {
        let model = StationMapModel.bundled()
        model.show(Self.region(span: 0.05))
        #expect(!model.links(keeping: []).isEmpty)
        model.follow(Self.region(span: 0.19))
        let shown = Set(model.stations.map(\.id))
        #expect(model.links(keeping: []).allSatisfy { shown.contains($0.id) })
        #expect(model.links(keeping: ["Q801046"]).contains { $0.id == "Q801046" })
        model.follow(Self.region(span: 0.8))
        #expect(model.links(keeping: ["Q801046"]).isEmpty)
    }

    @Test func aKeptStationTakesThePlaceOfTheOnesItWouldCover() {
        let model = StationMapModel.bundled()
        model.show(StationDatabaseTests.japan)
        #expect(model.stations.contains { $0.id == "Q283196" })
        let pins = model.pins(keeping: ["Q800953"])
        #expect(pins.last?.id == "Q800953")
        #expect(!pins.contains { $0.id == "Q283196" })
        #expect(pins.count > 1)
    }

    @Test func theMeasuredScaleWinsOverTheSpanOfATurnedMap() {
        let model = StationMapModel.bundled()
        let level = Self.region(span: 0.2)
        model.show(level)
        let shown = model.stations.map(\.id)
        let turned = Self.region(span: 0.4)
        let scale = StationDensity.scale(of: level, width: StationMapDefaults.size.width)
        model.thin(turned, scale: scale)
        #expect(model.stations.map(\.id) == shown)
        model.show(turned, scale: scale)
        #expect(Set(model.stations.map(\.id)).isSuperset(of: shown))
        model.show(turned)
        #expect(!Set(model.stations.map(\.id)).isSuperset(of: shown))
    }

    nonisolated static func region(span: Double) -> MKCoordinateRegion {
        MKCoordinateRegion(
            center: StationMapDefaults.start.center,
            span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
        )
    }

    @Test func unreadableDataShowsAnError() throws {
        let model = StationMapModel(database: try StationDatabase(url: StationDatabaseTests.emptyFile()))
        model.show(StationMapDefaults.start)
        #expect(model.status == .unreadable)
        #expect(model.stations.isEmpty)
        #expect(model.lines.isEmpty)
    }

    @Test(arguments: [
        (0, 0, MapStatus.empty),
        (1, 1, MapStatus.stations(1)),
        (47, 262, MapStatus.part(47, total: 262)),
        (0, 2, MapStatus.part(0, total: 2)),
    ])
    func statusSaysHowManyStationsAreShown(shown: Int, total: Int, status: MapStatus) {
        #expect(StationMapModel.describe(shown: shown, total: total) == status)
    }

    @Test(arguments: [
        (MapStatus.missing, "駅のデータがありません", "The station data is missing"),
        (MapStatus.loading, "駅を読み込んでいます", "Loading stations"),
        (MapStatus.unreadable, "駅のデータを読み込めませんでした", "Could not read the station data"),
        (MapStatus.empty, "この範囲にJRの駅はありません", "No JR stations here"),
        (MapStatus.stations(1), "JRの駅 1件", "1 JR station"),
        (MapStatus.stations(42), "JRの駅 42件", "42 JR stations"),
        (MapStatus.part(47, total: 262), "JRの駅 262件中47件", "47 of 262 JR stations"),
    ])
    func statusIsJapaneseWithAnEnglishTranslation(status: MapStatus, japanese: String, english: String) throws {
        #expect(try Self.read(status, "ja") == japanese)
        #expect(try Self.read(status, "en") == english)
    }

    static func map(_ model: StationMapModel, fix: UserFix) -> StationMapView {
        StationMapView(
            model: model, locator: MapLocator(), fix: fix, selected: SelectedStation(StationSample.kyoto),
            showsStations: true,
            places: MapPlacePins(places: MapPlaceSample.all, selectedID: MapPlaceSample.toji.id) { _ in },
            onSelect: { _ in }, onTap: { _ in }, onSettle: { _ in }, onMove: {}, motion: ShinkansenMotion()
        )
    }

    static func read(_ status: MapStatus, _ language: String) throws -> String {
        String(localized: status.text, bundle: try AppStrings.bundle(language), locale: Locale(identifier: language))
    }

    @Test func hostedMapLoadsStationsWhenTheCameraSettles() async throws {
        let model = StationMapModel.bundled()
        let window = try Host.show(
            VStack {
                Self.map(model, fix: LocationFixtures.yurakucho)
                Self.map(model, fix: LocationFixtures.approximate)
            }
        )
        for _ in 0..<40 where model.status == .loading {
            try await Host.settle()
        }
        try await Host.settle()
        #expect(model.status != .loading)
        #expect(!model.stations.isEmpty)
        window.isHidden = true
    }
}
