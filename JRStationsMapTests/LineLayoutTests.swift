import CoreGraphics
import Foundation
import Testing

@testable import JRStationsMap

struct LineLayoutTests {
    @Test func aLineWithoutBranchesIsOneGroup() {
        let groups = LineLayout.groups(of: LineSample.nara)
        #expect(groups.map(\.kind) == [.main])
        #expect(groups.first?.stops.count == 21)
    }

    @Test func branchesFollowTheMainLineAndNameTheirJunction() {
        let groups = LineLayout.groups(of: LineSample.suigun)
        #expect(groups.map(\.id) == [LineLayout.mainID, LineSample.junction])
        #expect(groups[1].kind == .branch(LocalizedText(japanese: "上菅谷駅", english: "Kami-Sugaya Station")))
        #expect(groups[1].stops.map(\.station.name.english).last == "Hitachi-Ōta Station")
    }

    @Test func separatePiecesAndUnknownJunctionsHaveTheirOwnKind() {
        #expect(LineLayout.kind(of: "part-3", names: [:]) == .part(3))
        #expect(LineLayout.kind(of: "Q1", names: [:]) == .branch(nil))
        #expect(LineLayout.kind(of: "part-x", names: [:]) == .branch(nil))
        #expect(LineLayout.kind(of: LineLayout.mainID, names: [:]) == .main)
    }

    @Test func mainStopsComeFirstEvenWhenABranchIsListedEarlier() {
        let branch = LineSample.stop(1, "B", ["支", "Branch"], at: [35, 135], nil).branching(from: "part-2")
        let main = LineSample.stop(2, "M", ["本", "Main"], at: [35, 136], nil)
        let profile = LineProfile(line: LineSample.naraLine, stops: [branch, main])
        #expect(LineLayout.groups(of: profile).map(\.kind) == [.main, .part(2)])
    }

    @Test func coveredStopsBecomeStretchesOfTheirPopularLine() {
        let stretches = LineLayout.stretches(of: LineSample.tokaido)
        #expect(stretches.map(\.line.id) == [LineSample.biwakoID, LineSample.kyotoID, LineSample.kobeID])
        #expect(stretches.map(\.start.name.japanese) == ["米原駅", "京都駅", "三ノ宮駅"])
        #expect(stretches.map(\.end.name.japanese) == ["山科駅", "大阪駅", "神戸駅"])
        #expect(stretches[0].id == "\(LineSample.biwakoID) Q801158")
    }

    @Test func aStretchEndsWhereNoPopularNameCoversTheLine() {
        let stops = [
            LineSample.stop(1, "A", ["A", "A"], at: [35, 135], nil).covered(by: LineSample.kyotoID),
            LineSample.stop(2, "B", ["B", "B"], at: [35, 135], nil),
            LineSample.stop(3, "C", ["C", "C"], at: [35, 135], nil).covered(by: LineSample.kyotoID),
            LineSample.stop(4, "D", ["D", "D"], at: [35, 135], nil).covered(by: "unknown"),
        ]
        let profile = LineProfile(line: LineSample.tokaidoLine, stops: stops, covering: [LineSample.kyotoLine])
        let stretches = LineLayout.stretches(of: profile)
        #expect(stretches.map(\.start.id) == ["A", "C"])
        #expect(stretches.map(\.end.id) == ["A", "C"])
        #expect(LineLayout.stretches(of: LineSample.nara).isEmpty)
    }

    @Test func stationNumbersDropTheCompanyPrefix() {
        #expect(LineLayout.number("JR-D01") == "D01")
        #expect(LineLayout.number("JY17") == "JY17")
        #expect(LineLayout.number("") == nil)
        #expect(LineLayout.number(nil) == nil)
    }

    @Test func aStationListedTwiceCountsOnce() {
        let stop = LineSample.naraStops[0]
        let again = LineStop(station: stop.station, sequence: 30, code: nil)
        let profile = LineProfile(line: LineSample.naraLine, stops: [stop, again])
        #expect(LineLayout.stationCount(of: profile) == 1)
        #expect(LineLayout.stationCount(of: LineSample.nara) == 21)
    }

    @Test(arguments: [
        LineGroupKind.main, .branch(LocalizedText(japanese: "上菅谷駅", english: "Kami-Sugaya Station")), .branch(nil),
        .part(2),
    ])
    @MainActor func everyKindOfGroupHasATitle(kind: LineGroupKind) {
        _ = LineStopList.title(kind, locale: Locale(identifier: "en"))
        _ = LineStopList.title(kind, locale: Locale(identifier: "ja"))
    }

    @Test func rowsKnowWhereTheyStandOnTheRail() {
        #expect(LineStopPosition(index: 0, count: 3) == LineStopPosition(index: 0, count: 3))
        #expect(LineStopPosition(index: 0, count: 3).isFirst)
        #expect(!LineStopPosition(index: 1, count: 3).isFirst && !LineStopPosition(index: 1, count: 3).isLast)
        #expect(LineStopPosition(index: 2, count: 3).isLast)
        let single = LineStopPosition(index: 0, count: 1)
        #expect(single.isFirst && single.isLast)
    }
}

struct LineTraceTests {
    @Test func theNaraLineRunsOnTrackFromKyotoToNara() throws {
        let trace = LineSample.nara.trace
        let legs = trace.runs.flatMap(\.legs)
        #expect(legs.count == 20)
        #expect(!legs.contains { $0.kind == .straight })
        #expect(legs.filter { $0.kind == .borrowed }.count == 2)
        #expect(trace.paths.count == 1)
        #expect(trace.stations.count == 21)
        let stations = LineSample.naraStops.map(\.station.coordinate)
        #expect(zip(trace.stations, stations).allSatisfy { $0.meters(to: $1) <= TraceGeometry.near })
        #expect(trace.ends == [trace.paths[0].first, trace.paths[0].last].compactMap { $0 })
        #expect(trace.usesShape)
        #expect(trace.projection != nil)
    }

    @Test func theKyotoLineBorrowsTheTrackOutOfKyotoStation() {
        let legs = LineSample.kyoto.trace.runs.flatMap(\.legs)
        #expect(legs.first?.kind == .borrowed)
        #expect(legs.dropFirst().allSatisfy { $0.kind == .own })
    }

    @Test func withoutAShapeTheStationsAreJoinedAndBranchesStartAtTheirJunction() {
        let trace = LineSample.suigun.trace
        #expect(!trace.usesShape)
        #expect(trace.paths.count == 2)
        let junction = LineSample.suigunStops.first { $0.station.id == LineSample.junction }?.station.coordinate
        #expect(trace.paths[1].first == junction)
        #expect(trace.paths[1].count == 10)
        let main = LineSample.suigunMain.map(\.station.coordinate)
        #expect(trace.ends == [main[0], main[main.count - 1]])
    }

    @Test func aLineWithoutStopsOrShapeHasNothingToDraw() {
        let trace = LineTrace.plan(LineProfile(line: LineSample.naraLine, stops: []), own: []) { _, _ in [] }
        #expect(trace == LineTrace())
        #expect(trace.paths.isEmpty && trace.stations.isEmpty && trace.ends.isEmpty)
        #expect(!trace.usesShape)
        #expect(trace.projection == nil)
    }

    @Test func theProjectionFitsTheLineInsideTheInset() throws {
        let points = [Coordinate(latitude: 35, longitude: 135), Coordinate(latitude: 36, longitude: 136)]
        let projection = try #require(TraceProjection(points))
        let size = CGSize(width: 300, height: 200)
        let southWest = projection.point(points[0], in: size, inset: 10)
        let northEast = projection.point(points[1], in: size, inset: 10)
        #expect(abs(southWest.y - 190) < 0.001)
        #expect(abs(northEast.y - 10) < 0.001)
        #expect(northEast.x > southWest.x)
        #expect(abs((southWest.x + northEast.x) / 2 - 150) < 0.001)
    }

    @Test func aSinglePointSitsInTheMiddle() throws {
        let point = Coordinate(latitude: 35, longitude: 135)
        let projection = try #require(TraceProjection([point]))
        let placed = projection.point(point, in: CGSize(width: 100, height: 50), inset: 0)
        #expect(abs(placed.x - 50) < 0.001)
        #expect(abs(placed.y - 25) < 0.001)
    }
}
