import Foundation
import Testing

@testable import JRStationsMap

struct LineProfileTests {
    static let kyotoLine = "Q1195820-jr-west"
    static let tokaidoWest = "Q1190152-jr-west"
    static let suigun = "Q1056202-jr-east"

    @Test func aPopularLineNamesTheOfficialLinesItRunsOver() async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: Self.kyotoLine))
        #expect(profile.isPopularName)
        #expect(profile.symbol == "A")
        let section = try #require(profile.sections.first)
        #expect(section.line.id == Self.tokaidoWest)
        #expect(section.start.japanese == "京都駅")
        #expect(section.end.japanese == "大阪駅")
        #expect(profile.stops.first?.code == "JR-A31")
        #expect(profile.covering.isEmpty)
    }

    @Test func anOfficialLineKnowsThePopularNamesOfItsStretches() async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: Self.tokaidoWest))
        #expect(!profile.isPopularName)
        #expect(profile.sections.isEmpty)
        #expect(profile.covering.map(\.name.japanese) == ["琵琶湖線", "JR京都線", "JR宝塚線", "JR神戸線"])
        let stretches = LineLayout.stretches(of: profile)
        let kyoto = try #require(stretches.first { $0.line.id == Self.kyotoLine })
        #expect(kyoto.start.name.japanese == "京都駅")
        #expect(kyoto.end.name.japanese == "大阪駅")
    }

    @Test func branchesAreGroupedUnderTheirJunction() async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: Self.suigun))
        let groups = LineLayout.groups(of: profile)
        #expect(groups.count == 2)
        #expect(groups.last?.kind == .branch(profile.branchNames[LineSample.junction]))
        #expect(profile.branchNames[LineSample.junction]?.japanese == "上菅谷駅")
        #expect(profile.stops.count == groups.map(\.stops.count).reduce(0, +))
    }

    @Test func theNaraLineIsDrawnOnTrackAllTheWayToNara() async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: StationLibraryTests.naraLine))
        let legs = profile.trace.runs.flatMap(\.legs)
        #expect(!legs.contains { $0.kind == .straight })
        #expect(legs.contains { $0.kind == .borrowed })
        let nara = try #require(profile.stops.last?.station.coordinate)
        let end = try #require(profile.trace.paths.first?.last)
        #expect(end.meters(to: nara) <= TraceGeometry.near)
        #expect(profile.trace.ends.last == end)
    }

    @Test func theYamanoteLineAndTheOsakaLoopGoTheShortWayRound() async throws {
        let library = try StationLibrary.bundled()
        for id in [Self.yamanote, Self.osakaLoop] {
            let profile = try #require(try await library.line(id: id))
            let legs = profile.trace.runs.flatMap(\.legs)
            #expect(!legs.contains { $0.kind == .straight })
            #expect(legs.allSatisfy { Self.ratio(of: $0) < 3 })
        }
    }

    @Test func everyLineIsDrawnFromItsFirstStationToItsLast() async throws {
        let library = try StationLibrary.bundled()
        let database = try SQLiteConnection(url: StationDatabase.bundledURL())
        let ids = try database.rows("SELECT id FROM line ORDER BY id") { $0.text(0) }
        #expect(ids.count > 200)
        var straight = 0
        for id in ids {
            let profile = try #require(try await library.line(id: id))
            let runs = TracePlanner.stationRuns(of: profile)
            #expect(profile.trace.runs.count == runs.count)
            for (run, stations) in zip(profile.trace.runs, runs) {
                #expect(Self.dots(of: run, sitOn: stations))
                #expect(run.legs.allSatisfy { Self.ratio(of: $0) < 4 })
                straight += run.legs.filter { $0.kind == .straight }.count
            }
        }
        #expect(straight < 25)
    }

    static let yamanote = "Q693036-jr-east"
    static let osakaLoop = "Q1142127-jr-west"

    static func ratio(of leg: TraceLeg) -> Double {
        let straight = leg.points[0].meters(to: leg.points[leg.points.count - 1])
        return straight < 300 ? 1 : TraceGeometry.length(leg.points) / straight
    }

    static func dots(of run: TraceRun, sitOn stations: [StationSummary]) -> Bool {
        let near = zip(run.dots, stations).allSatisfy { $0.meters(to: $1.coordinate) <= TraceGeometry.near + 1 }
        let ends = run.legs.isEmpty || (run.points.first == run.dots.first && run.points.last == run.dots.last)
        return near && run.dots.count == stations.count && ends
    }

    @Test func linesAskedByIDComeBackInTheSameOrder() async throws {
        let library = try StationLibrary.bundled()
        let found = try await library.lines(ids: [Self.suigun, "missing", Self.kyotoLine])
        #expect(found.map(\.id) == [Self.suigun, Self.kyotoLine])
        #expect(try await library.lines(ids: []).isEmpty)
        #expect(try await library.branchNames([]).isEmpty)
    }

    @Test func coveringLinesAreListedOnceInTheOrderTheyAppear() {
        let ids = StationLibrary.coveringIDs(LineSample.tokaidoStops)
        #expect(ids == [LineSample.biwakoID, LineSample.kyotoID, LineSample.kobeID])
    }
}
