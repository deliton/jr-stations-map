import Foundation
import Testing

@testable import JRStationsMap

struct StationSearchTests {
    @Test(arguments: ["kyoto", "Kyōto", "京都", "きょうと", "KYOTO"])
    func kyotoStationIsTheFirstAnswer(query: String) async throws {
        let results = try await StationLibrary.bundled().search(query)
        #expect(results.stations.first?.id == StationLibraryTests.kyoto)
        #expect(results.query == query)
    }

    @Test func linesMatchWithoutMacrons() async throws {
        let results = try await StationLibrary.bundled().search("tokaido")
        #expect(results.lines.contains { $0.name.english == "Tōkaidō Shinkansen" })
        #expect(results.stations.isEmpty)
    }

    @Test func japaneseMatchesInsideTheName() async throws {
        let results = try await StationLibrary.bundled().search("嵯峨野")
        #expect(results.lines.map(\.name.japanese) == ["嵯峨野線"])
    }

    @Test(arguments: ["", "   ", "-", "\"", "*", "("])
    func punctuationFindsNothing(query: String) async throws {
        let results = try await StationLibrary.bundled().search(query)
        #expect(results.isEmpty)
    }

    @Test func searchOperatorsAreReadAsWords() async throws {
        let results = try await StationLibrary.bundled().search("AND")
        #expect(results.places.contains { $0.name.english.localizedCaseInsensitiveContains("and") })
    }

    @Test func placesAreFoundByName() async throws {
        let results = try await StationLibrary.bundled().search("Kyoto Tower")
        let tower = try #require(results.places.first)
        #expect(tower.id == "Q1201304")
        #expect(tower.category == "view")
        #expect(tower.city?.english == "Shimogyō-ku, Kyoto")
    }

    @Test func nothingMatchesNonsense() async throws {
        let results = try await StationLibrary.bundled().search("zzzzqx")
        #expect(results.stations.isEmpty && results.lines.isEmpty && results.places.isEmpty)
        #expect(SearchResults.none("x") == SearchResults(query: "x", stations: [], lines: [], places: []))
    }

    @Test func resultsAreCapped() async throws {
        let results = try await StationLibrary.bundled().search("駅")
        #expect(results.stations.count == StationLibrary.searchLimit)
    }

    @Test func ftsQueryQuotesEveryWord() {
        #expect(StationLibrary.ftsQuery("kyo  to") == "\"kyo\"* \"to\"*")
        #expect(StationLibrary.ftsQuery("a\"b") == "\"ab\"*")
        #expect(StationLibrary.ftsQuery(" \" ") == "\"\"")
    }
}
