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

    @Test func theLineCarriesItsShapeForTheTrace() async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: StationLibraryTests.naraLine))
        #expect(!profile.shape.isEmpty)
        let trace = LineTrace(profile: profile)
        #expect(trace.paths.allSatisfy { $0.count > 1 })
        #expect(trace.ends.count == 2)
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
