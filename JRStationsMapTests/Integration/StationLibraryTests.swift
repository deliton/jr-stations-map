import Foundation
import Testing

@testable import JRStationsMap

struct StationLibraryTests {
    static let kyoto = "Q801046"
    static let naraLine = "Q1157044-jr-west"

    @Test func datasetDescribesTheBundledData() async throws {
        let info = try await StationLibrary.bundled().dataset()
        #expect(info.schemaVersion >= 3)
        #expect(info.stationCount > 4000)
        #expect(info.fetchedOn != nil)
        #expect(info.attribution?.contains("Wikidata") == true)
        #expect(info.schemaVersion >= 4)
        #expect(info.hasPlaces)
    }

    @Test func kyotoStationCarriesItsNamesCodesAndCompanies() async throws {
        let station = try #require(try await StationLibrary.bundled().station(id: Self.kyoto))
        #expect(station.summary.name == LocalizedText(japanese: "京都駅", english: "Kyōto Station"))
        #expect(station.summary.reading == "きょうとえき")
        #expect(station.summary.city?.japanese == "京都市下京区")
        #expect(station.prefecture?.english == "Kyoto Prefecture")
        #expect(station.openedYear == 1877)
        #expect(station.codes.contains("JR-A31"))
        #expect(station.operators.map(\.id) == ["jr-central", "jr-west"])
        #expect(station.about?.japanese.hasPrefix("京都駅は") == true)
        #expect(!station.photos.isEmpty)
        #expect(station.otherLines.contains { $0.lineName.japanese == "烏丸線" })
    }

    @Test func stationLinesUseTheNamesPeopleKnow() async throws {
        let station = try #require(try await StationLibrary.bundled().station(id: Self.kyoto))
        let names = station.lines.map(\.line.name.japanese)
        #expect(names.contains("JR京都線"))
        #expect(names.contains("嵯峨野線"))
        #expect(names.contains("奈良線"))
        #expect(!names.contains("東海道本線"))
        #expect(!names.contains("山陰本線"))
        #expect(names.last == "東海道新幹線")
        #expect(station.lines.first { $0.line.name.japanese == "奈良線" }?.code == "JR-D01")
    }

    @Test func maibaraKeepsJRCentralsTokaidoLineBesideTheBiwakoLine() async throws {
        let station = try #require(try await StationLibrary.bundled().station(id: "Q801158"))
        let ids = station.lines.map(\.id)
        #expect(ids.contains("Q804135-jr-west"))
        #expect(ids.contains("Q1190152-jr-central"))
        #expect(!ids.contains("Q1190152-jr-west"))
        #expect(!ids.contains("Q1318747-jr-west"))
        let tokaido = station.lines.filter { $0.line.name.japanese == "東海道本線" }
        #expect(tokaido.map(\.line.operatorName.japanese) == ["東海旅客鉄道"])
    }

    @Test(arguments: [
        ("Q800894", "山手線"), ("Q801447", "山手線"), ("Q1131139", "JRゆめ咲線"), ("Q855755", "学研都市線"),
    ])
    func aLineWithItsOwnOfficialSectionIsShownAtItsStations(id: String, line: String) async throws {
        let library = try StationLibrary.bundled()
        let station = try #require(try await library.station(id: id))
        let found = try #require(station.lines.first { $0.line.name.japanese == line })
        #expect(try await library.line(id: found.id)?.covering.isEmpty == true)
    }

    @Test func unknownIDsFindNothing() async throws {
        let library = try StationLibrary.bundled()
        #expect(try await library.station(id: "none") == nil)
        #expect(try await library.line(id: "none") == nil)
        #expect(try await library.place(id: "none") == nil)
        #expect(try await library.places(near: "none").isEmpty)
        #expect(try await library.history(stationID: "none").isEmpty)
    }

    @Test func historyHasTheStationTimelineAndItsTown() async throws {
        let history = try await StationLibrary.bundled().history(stationID: Self.kyoto)
        #expect(history.events.first?.year == 1877)
        #expect(history.events.map(\.year) == history.events.map(\.year).sorted())
        #expect(history.sources.first?.license == "CC BY-SA 4.0")
        #expect(history.sources.first?.notice.japanese.contains("ウィキペディア") == true)
        let town = try #require(history.town)
        #expect(town.name.english == "Shimogyō Ward")
        #expect(!town.highlights.isEmpty)
        #expect(!town.sources.isEmpty)
        #expect(!history.isEmpty)
    }

    @Test func lineListsItsStationsInOrder() async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: Self.naraLine))
        #expect(profile.line.name.english == "Nara Line")
        #expect(profile.line.operatorName.english == "JR West")
        #expect(profile.line.towardEnd?.japanese == "奈良")
        #expect(profile.stops.first?.station.id == Self.kyoto)
        #expect(profile.stops.map(\.sequence) == profile.stops.map(\.sequence).sorted())
        #expect(profile.stops.count > 10)
    }

    @Test func aStationJustOutsideTheFirstBoxCanBeTheNearest() async throws {
        let library = try StationLibrary.bundled()
        let near = try await library.nearestStations(to: Coordinate(latitude: 35.216, longitude: 139.924), limit: 1)
        #expect(near.first?.station.name.japanese == "上総湊駅")
        #expect(near.first.map { $0.meters < 5000 } == true)
    }

    @Test func nearestStationsAreSortedByDistance() async throws {
        let library = try StationLibrary.bundled()
        let akashi = Coordinate(latitude: 34.69, longitude: 135.0)
        let near = try await library.nearestStations(to: akashi, limit: 3)
        #expect(near.count == 3)
        #expect(near.first?.station.name.japanese == "西明石駅")
        #expect(near.map(\.meters) == near.map(\.meters).sorted())
        #expect(try await library.nearestStations(to: Coordinate(latitude: 0, longitude: 0), limit: 3).isEmpty)
    }

    @Test func distanceBetweenCoordinatesIsInMeters() {
        let kyoto = Coordinate(latitude: 34.985556, longitude: 135.758611)
        let osaka = Coordinate(latitude: 34.702485, longitude: 135.495951)
        #expect(abs(kyoto.meters(to: osaka) - 39_670) < 500)
        #expect(kyoto.meters(to: kyoto) == 0)
    }

    @Test func answersComeFromTheCacheTheSecondTime() async throws {
        let library = try StationLibrary.bundled()
        #expect(await library.cachedCount == 0)
        let first = try await library.station(id: Self.kyoto)
        let count = await library.cachedCount
        let second = try await library.station(id: Self.kyoto)
        #expect(first == second)
        #expect(await library.cachedCount == count)
        _ = try await library.station(id: "none")
        #expect(await library.cachedCount == count + 1)
    }

    @Test func missingFileFailsToOpen() {
        #expect(throws: StationDatabaseError.open("unable to open database file")) {
            try StationLibrary(url: URL(fileURLWithPath: "/nonexistent/jr-stations.sqlite"))
        }
    }

    @Test func theLibraryAnswersThroughTheStoreProtocol() async throws {
        let store: any StationStore = try StationLibrary.bundled()
        #expect(try await store.history(stationID: Self.kyoto).events.isEmpty == false)
        #expect(try await store.places(near: Self.kyoto).first?.name.english == "Kyoto Tower")
        let near = try await store.nearestStations(to: Coordinate(latitude: 34.9855, longitude: 135.7586), limit: 1)
        #expect(near.first?.id == Self.kyoto)
    }

    @Test func aBrokenStoreFailsEveryQuestion() async {
        let store: any StationStore = FailingStore()
        await #expect(throws: StationDatabaseError.self) { try await store.history(stationID: "a") }
        await #expect(throws: StationDatabaseError.self) { try await store.places(near: "a") }
        await #expect(throws: StationDatabaseError.self) {
            try await store.nearestStations(to: Coordinate(latitude: 0, longitude: 0), limit: 1)
        }
    }

    @Test func historyEntriesKeepTheirTextAndSource() async throws {
        let history = try await StationLibrary.bundled().history(stationID: Self.kyoto)
        let first = try #require(history.events.first)
        #expect(first.text.japanese.contains("京都停車場"))
        #expect(first.sourceID == "S1")
        let source = try #require(history.sources.first)
        #expect(source.id == "S1")
        #expect(source.title == "京都駅")
        #expect(source.url?.host() == "ja.wikipedia.org")
        #expect(source.historyURL?.query()?.contains("action=history") == true)
        #expect(source.licenseURL?.host() == "creativecommons.org")
        #expect(history.town?.events.first?.year == 1889)
    }

    @Test func glossaryTermsHaveAReadingAndAnExplanation() async throws {
        let history = try await StationLibrary.bundled().history(stationID: "Q5359644")
        let term = try #require(history.glossary.first)
        #expect(term.term == LocalizedText(japanese: "春日", english: "Kasuga"))
        #expect(term.reading == nil)
        #expect(term.explanation.english.contains("Kasuga Shrine"))
    }

    @Test func photosCarryTheirCredit() async throws {
        let station = try #require(try await StationLibrary.bundled().station(id: Self.kyoto))
        let photo = try #require(station.photos.first)
        #expect(photo.author == "663highland")
        #expect(photo.license == "CC BY-SA 4.0")
        #expect(photo.width > photo.height)
        #expect(photo.caption?.japanese.contains("京都駅") == true)
        #expect(photo.url.absoluteString.contains("960px"))
        #expect(photo.largeURL?.absoluteString.contains("1920px") == true)
        #expect(photo.sourceURL?.host() == "commons.wikimedia.org")
        #expect(station.buildingYear == nil)
    }

    static func line(id: String, name: String) -> LineSummary {
        LineSummary(
            id: id,
            name: LocalizedText(japanese: name, english: name),
            colorHex: nil,
            kind: .conventional,
            operatorName: LocalizedText(japanese: "JR", english: "JR"),
            towardStart: nil,
            towardEnd: nil
        )
    }
}
