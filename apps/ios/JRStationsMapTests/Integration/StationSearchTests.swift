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

    @Test(arguments: [
        ("代々木公園", "Park"), ("相模湖", "Nature"), ("別府温泉", "Onsen"), ("海遊館", "Leisure"),
        ("三内丸山遺跡", "Historic site"),
    ])
    func placesSayWhatTheyAre(name: String, kind: String) async throws {
        let results = try await StationLibrary.bundled().search(name)
        let place = try #require(results.places.first { $0.name.japanese == name })
        let city = try #require(place.city?.english)
        #expect(SearchResult(place: place).meta.english == "\(kind) · \(city)")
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

    @Test(arguments: [("toji", "Q1046403"), ("Tō-ji", "Q1046403"), ("東寺", "Q1046403")])
    func placesAreFoundWithAndWithoutTheirHyphen(query: String, id: String) async throws {
        let results = try await StationLibrary.bundled().search(query)
        #expect(results.places.first?.id == id)
    }

    @Test(arguments: ["sanyo", "San'yō", "さんよう", "山陽"])
    func linesAreFoundByReadingRomajiAndName(query: String) async throws {
        let results = try await StationLibrary.bundled().search(query)
        #expect(results.lines.contains { $0.name.japanese == "山陽本線" })
    }

    @Test(arguments: ["shinosaka", "Shin-Osaka", "シンオオサカ", "ｓｈｉｎｏｓａｋａ"])
    func stationsAreFoundWithoutHyphensInKatakanaAndFullWidth(query: String) async throws {
        let results = try await StationLibrary.bundled().search(query)
        #expect(results.stations.first?.name.japanese == "新大阪駅")
    }

    @Test func aLineIsFoundByTheMiddleOfItsJapaneseName() async throws {
        let results = try await StationLibrary.bundled().search("京都線")
        #expect(results.lines.first?.name.japanese == "JR京都線")
    }

    @Test func romajiDoesNotMatchInTheMiddleOfAWord() async throws {
        let results = try await StationLibrary.bundled().search("toji")
        #expect(!results.lines.contains { $0.name.english == "Yamatoji Line" })
    }

    @Test func stationResultsCarryTheLinesPeopleKnow() async throws {
        let results = try await StationLibrary.bundled().search("kyoto")
        let lines = try #require(results.stationLines[StationLibraryTests.kyoto]).map(\.name.japanese)
        #expect(lines.contains("JR京都線"))
        #expect(lines.contains("奈良線"))
        #expect(!lines.contains("東海道本線"))
        #expect(Set(lines).count == lines.count)
        #expect(try await StationLibrary.bundled().linesServing([]).isEmpty)
    }

    @Test func katakanaIsAlsoSearchedAsHiragana() {
        let query = SearchQuery(" キョウト ")
        #expect(query.text == "キョウト")
        #expect(query.kana == "きょうと")
        #expect(query.match == "(\"キョウト\"*) OR (\"きょうと\"*)")
        #expect(SearchQuery("kyoto").match == "\"kyoto\"*")
        #expect(SearchQuery("ｋｙｏｔｏ").text == "kyoto")
    }
}
