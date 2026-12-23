import Foundation
import Testing

@testable import JRStationsMap

struct PlaceDataTests {
    @Test func placesNearAStationComeInRankOrder() async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(latest: true))
        let places = try await library.places(near: "S1")
        let place = try #require(places.first)
        #expect(place.id == "P1")
        #expect(place.category == "temple")
        #expect(place.name == LocalizedText(japanese: "東寺", english: "Tō-ji"))
        #expect(place.coordinate == Coordinate(latitude: 34.980, longitude: 135.747))
        #expect(place.meters == 1200)
        #expect(place.walkMinutes == 15)
        #expect(place.stops == nil)
        #expect(place.ferryMinutes == nil)
        #expect(try await library.dataset().placeCount == 1)
    }

    @Test func nearbyPlacesCarryTheirPhotoAndTheStationToRideTo() async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(latest: true))
        let walk = try #require(try await library.places(near: "S1").first)
        #expect(walk.via == nil)
        #expect(walk.photo?.author == "Someone")
        #expect(walk.photo?.caption == LocalizedText(japanese: "東寺", english: "Tō-ji"))
        #expect(walk.photo?.url.absoluteString == "https://upload.wikimedia.org/960.jpg")
        let ride = try #require(try await library.places(near: "S2").first)
        #expect(ride.stops == 2)
        #expect(ride.walkMinutes == 4)
        #expect(ride.via == LocalizedText(japanese: "東寺前駅", english: "Tōjimae Station"))
    }

    @Test func kyotoListsItsRidesWithTheStationToRideTo() async throws {
        let nearby = try await StationLibrary.bundled().places(near: StationLibraryTests.kyoto)
        let tower = try #require(nearby.first { $0.id == "Q1201304" })
        #expect(tower.photo != nil)
        #expect(tower.via == nil)
        let inari = try #require(nearby.first { $0.id == "Q714828" })
        #expect(inari.stops == 2)
        #expect(inari.via?.english == "Inari Station")
    }

    @Test func miyajimaIsAFerryAwayFromItsStation() async throws {
        let library = try StationLibrary.bundled()
        let shrine = try #require(try await library.places(near: "Q875417").first { $0.id == "Q191763" })
        #expect(shrine.ferryMinutes == 10)
        #expect(shrine.stops == nil)
        let place = try #require(try await library.place(id: "Q191763"))
        #expect(place.stations.map(\.ferryMinutes) == [10])
    }

    @Test(arguments: [true, false])
    func aPlaceCarriesItsTextPhotosAndStations(latest: Bool) async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(latest: latest))
        let place = try #require(try await library.place(id: "P1"))
        #expect(place.city?.english == (latest ? "Minami-ku, Kyoto" : nil))
        #expect(place.formalName == "教王護国寺")
        #expect(place.founded == "796")
        #expect(place.heightMeters == 54.8)
        #expect(place.heritage == "world_heritage")
        #expect(place.summary?.english == "A Shingon temple.")
        #expect(place.history?.japanese == "796年に創建。")
        #expect(place.website?.absoluteString == (latest ? "https://toji.or.jp/" : nil))
        #expect(place.notes?.english == "Market on the 21st")
        #expect(place.photos.map(\.author) == ["Someone"])
        #expect(place.dataSource == "test")
        #expect(place.sources.map(\.title) == (latest ? ["東寺"] : []))
        #expect(place.sources.first?.notice.english == (latest ? "Source: Wikipedia" : nil))
        #expect(place.stations.count == 1)
        let station = try #require(place.stations.first)
        #expect(station.station.name.english == "Tōjimae Station")
        #expect(station.walkMinutes == 15)
    }

    @Test func placesAreFoundBySearch() async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(latest: true))
        let results = try await library.search("Tō-ji")
        let hit = try #require(results.places.first)
        #expect(hit.id == "P1")
        #expect(hit.city?.japanese == "京都市南区")
        #expect(results.stations.isEmpty)
    }

    @Test func stationsKeepTheirBuildingYearAndOtherCompanies() async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(latest: true))
        let station = try #require(try await library.station(id: "S1"))
        #expect(station.buildingYear == 1997)
        let other = try #require(station.otherLines.first)
        #expect(other.operatorName == LocalizedText(japanese: "近畿日本鉄道", english: "Kintetsu"))
        #expect(other.lineName.english == "Kyoto Line")
        #expect(station.photos.isEmpty)
    }

    @Test func kyotoTowerComesFromTheBundledData() async throws {
        let library = try StationLibrary.bundled()
        let tower = try #require(try await library.place(id: "Q1201304"))
        #expect(tower.name.japanese == "京都タワー")
        #expect(tower.dataSource == "wikidata")
        #expect(tower.city?.english == "Shimogyō-ku, Kyoto")
        #expect(tower.stations.map(\.station.id).first == StationLibraryTests.kyoto)
        #expect(tower.stations.map(\.walkMinutes) == [4, 19, 22])
        let nearby = try await library.places(near: StationLibraryTests.kyoto)
        #expect(nearby.count > 5)
        #expect(nearby.map(\.walkMinutes).first == 4)
    }

    @Test(arguments: [
        ("https://toji.or.jp/", true),
        ("HTTP://example.com/a", true),
        ("javascript:alert(1)", false),
        ("mailto:a@example.com", false),
        ("not a site", false),
        ("", false),
    ])
    func onlyWebAddressesBecomeWebsites(text: String, isSite: Bool) {
        #expect((PlaceDetail.website(text) != nil) == isSite)
    }

    @Test func creditsComeFromTheBundledAttribution() async throws {
        let dataset = try await StationLibrary.bundled().dataset()
        #expect(dataset.credits.map(\.subject).contains("Line shapes"))
        #expect(dataset.credits.allSatisfy { !$0.source.isEmpty && !$0.source.hasSuffix(".") })
    }

    @Test func creditsKeepSentencesWithoutASubject() {
        let info = DatasetInfo(
            schemaVersion: 4, fetchedOn: nil, attribution: "Maps: OpenStreetMap contributors, ODbL. Thanks to all. ",
            stationCount: 0, placeCount: 0
        )
        #expect(info.credits.map(\.subject) == ["Maps", ""])
        #expect(info.credits.map(\.source) == ["OpenStreetMap contributors, ODbL", "Thanks to all"])
        let empty = DatasetInfo(schemaVersion: 4, fetchedOn: nil, attribution: nil, stationCount: 0, placeCount: 0)
        #expect(empty.credits.isEmpty)
    }
}
