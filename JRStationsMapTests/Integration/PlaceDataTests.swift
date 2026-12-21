import Foundation
import Testing

@testable import JRStationsMap

struct PlaceDataTests {
    @Test func placesNearAStationComeInRankOrder() async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(withCity: true))
        let places = try await library.places(near: "S1")
        let place = try #require(places.first)
        #expect(place.id == "P1")
        #expect(place.category == "temple")
        #expect(place.name == LocalizedText(japanese: "東寺", english: "Tō-ji"))
        #expect(place.coordinate == Coordinate(latitude: 34.980, longitude: 135.747))
        #expect(place.meters == 1200)
        #expect(place.walkMinutes == 15)
        #expect(place.stops == nil)
        #expect(try await library.dataset().placeCount == 1)
    }

    @Test(arguments: [true, false])
    func aPlaceCarriesItsTextPhotosAndStations(withCity: Bool) async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(withCity: withCity))
        let place = try #require(try await library.place(id: "P1"))
        #expect(place.city?.english == (withCity ? "Minami-ku, Kyoto" : nil))
        #expect(place.formalName == "教王護国寺")
        #expect(place.founded == "796")
        #expect(place.heightMeters == 54.8)
        #expect(place.heritage == "world_heritage")
        #expect(place.summary?.english == "A Shingon temple.")
        #expect(place.history?.japanese == "796年に創建。")
        #expect(place.hours?.english == "8:00 to 17:00")
        #expect(place.admission?.japanese == "境内は無料")
        #expect(place.notes?.english == "Market on the 21st")
        #expect(place.photos.map(\.author) == ["Someone"])
        #expect(place.stations.count == 1)
        let station = try #require(place.stations.first)
        #expect(station.station.name.english == "Tōjimae Station")
        #expect(station.walkMinutes == 15)
    }

    @Test func placesAreFoundBySearch() async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(withCity: true))
        let results = try await library.search("Tō-ji")
        let hit = try #require(results.places.first)
        #expect(hit.id == "P1")
        #expect(hit.city?.japanese == "京都市南区")
        #expect(results.stations.isEmpty)
    }

    @Test func stationsKeepTheirBuildingYearAndOtherCompanies() async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(withCity: true))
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
        #expect(tower.city?.english == "Shimogyō-ku, Kyoto")
        #expect(tower.stations.map(\.station.id).first == StationLibraryTests.kyoto)
        #expect(tower.stations.map(\.walkMinutes) == [4, 19, 22])
        let nearby = try await library.places(near: StationLibraryTests.kyoto)
        #expect(nearby.count > 5)
        #expect(nearby.map(\.walkMinutes).first == 4)
    }
}
