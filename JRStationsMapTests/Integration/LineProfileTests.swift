import CoreGraphics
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
        #expect(profile.trace.ends.last?.point == end)
    }

    @Test func theYamanoteLineAndTheOsakaLoopGoTheShortWayRound() async throws {
        let library = try StationLibrary.bundled()
        for id in [Self.yamanote, Self.osakaLoop] {
            let profile = try #require(try await library.line(id: id))
            let legs = profile.trace.runs.flatMap(\.legs)
            #expect(!legs.contains { $0.kind == .straight })
            #expect(legs.allSatisfy { Self.ratio(of: $0) < 3 })
            #expect(profile.trace.runs.first?.closing != nil)
            #expect(profile.trace.ends.count == 1)
        }
    }

    @Test func everyLineIsDrawnFromItsFirstStationToItsLast() async throws {
        let library = try StationLibrary.bundled()
        let database = try SQLiteConnection(url: StationDatabase.bundledURL())
        let ids = try database.rows("SELECT id FROM line ORDER BY id") { $0.text(0) }
        #expect(ids.count > 200)
        var straight = 0
        var loops: Set<String> = []
        for id in ids {
            let profile = try #require(try await library.line(id: id))
            let runs = TracePlanner.stationRuns(of: profile).flatMap { $0 }
            #expect(profile.trace.runs.count == runs.count)
            #expect(Self.isReadable(profile.trace))
            if profile.trace.runs.contains(where: { $0.closing != nil }) {
                loops.insert(id)
            }
            for (run, stations) in zip(profile.trace.runs, runs) {
                #expect(run.stations.starts(with: stations))
                #expect(Self.dots(of: run, sitOn: run.stations))
                #expect(run.legs.allSatisfy { Self.ratio(of: $0) < 4 })
                straight += run.legs.filter { $0.kind == .straight }.count
            }
        }
        #expect(straight < 15)
        #expect(loops == [Self.yamanote, Self.osakaLoop])
    }

    static let yamanote = "Q693036-jr-east"
    static let osakaLoop = "Q1142127-jr-west"

    static func isReadable(_ trace: LineTrace) -> Bool {
        guard let area = trace.area else { return false }
        let frame = TraceFrame(area: area, width: 361)
        let sketch = TraceSketch(trace: trace, frame: frame)
        let card = CGRect(origin: .zero, size: frame.size)
        let main = sketch.marks.filter(\.isMain)
        let isDrawn = !main.isEmpty && sketch.paths.allSatisfy { $0.allSatisfy(card.contains) }
        return isDrawn && names(of: sketch, sitClearIn: card)
    }

    static func names(of sketch: TraceSketch, sitClearIn card: CGRect) -> Bool {
        let rings = sketch.marks.map(\.ring)
        let texts = sketch.marks.map { mark in
            let count = CGFloat(StopName.short(mark.name.english).count)
            let size = mark.isMain ? CGSize(width: count * 8, height: 17) : CGSize(width: count * 6.5, height: 14)
            return (size: size, isMain: mark.isMain)
        }
        let line = sketch.paths.flatMap { TraceCurve.samples(along: $0, every: 3) }
        let boxes = TraceLabels(size: card.size, line: line, rings: rings).place(texts)
        return zip(boxes, sketch.marks).allSatisfy { box, mark in
            guard let box else { return !mark.isMain }
            return card.contains(box) && !rings.contains(where: box.intersects)
        }
    }

    @Test func theOtherLinesAroundAreDrawnBehind() async throws {
        let library = try StationLibrary.bundled()
        let nara = try #require(try await library.line(id: StationLibraryTests.naraLine))
        let area = try #require(nara.trace.area)
        let visible = TraceFrame(area: area, width: StationLibrary.widestCard).visible.grown(by: 0.25)
        let everything = try await library.shapes(zoom: StationLibrary.traceZoom)
        #expect(nara.trace.nearby.count > 5 && nara.trace.nearby.count < everything.count / 2)
        #expect(nara.trace.nearby.compactMap { TraceArea($0) }.allSatisfy { $0.meets(visible) })
        #expect(try await library.network(around: LineTrace(), besides: "").isEmpty)
    }

    @Test func aLongLineUsesTheCoarseShapesOfTheOthers() async throws {
        let library = try StationLibrary.bundled()
        let sanin = try #require(try await library.line(id: "Q1135170-jr-west"))
        let coarse = Set(try await library.shapes(zoom: 0).map(\.points))
        #expect(!sanin.trace.nearby.isEmpty)
        #expect(coarse.isSuperset(of: sanin.trace.nearby))
    }

    @Test func bothBranchesOfTheNaritaLineLeaveFromNarita() async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: "Q1070027-jr-east"))
        let groups = TracePlanner.stationRuns(of: profile)
        #expect(groups.count == 3)
        #expect(groups[1].map { $0.map(\.name.japanese) } == [["成田駅", "空港第2ビル駅", "成田空港駅"]])
        #expect(groups[2].first?.first?.name.japanese == "成田駅")
        #expect(profile.trace.ends.map(\.station.name.japanese) == ["佐倉駅", "松岸駅", "成田空港駅", "我孫子駅"])
        #expect(Set(profile.branchNames.values.map(\.japanese)) == ["成田駅"])
        #expect(profile.branchNames.count == 2)
    }

    @Test(arguments: [
        ("Q1070027-jr-east", "成田空港駅", ["佐倉駅", "酒々井駅", "成田駅", "空港第2ビル駅", "成田空港駅"]),
        ("Q1366263-jr-east", "浜川崎駅", ["川崎駅", "尻手駅", "八丁畷駅", "川崎新町駅", "小田栄駅", "浜川崎駅"]),
    ])
    func aStationOnABranchShowsTheWayThere(id: String, name: String, way: [String]) async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: id))
        let stop = try #require(profile.stops.first { $0.station.name.japanese == name })
        let stretch = try #require(LineStretch(stops: profile.stops, stationID: stop.station.id))
        #expect(stretch.stops.map(\.station.name.japanese) == way)
    }

    @Test func aStationOnATrackThatComesBackIsBetweenItsNeighbours() async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: "Q1190152-jr-east"))
        let stop = try #require(profile.stops.first { $0.station.name.japanese == "武蔵小杉駅" })
        let stretch = try #require(LineStretch(stops: profile.stops, stationID: stop.station.id))
        let names = stretch.stops.map(\.station.name.japanese)
        #expect(names.first == "東京駅")
        #expect(names.last == "熱海駅")
        #expect(!names.contains("川崎駅"))
    }

    @Test(arguments: [
        ("Q1078117-jr-kyushu", ["鳥栖駅", "長崎駅"]),
        ("Q1151119-jr-hokkaido", ["函館駅", "旭川駅"]),
        ("Q1190152-jr-east", ["東京駅", "熱海駅", "羽沢横浜国大駅"]),
    ])
    func branchesThatReachForEachOtherAreJoined(id: String, ends: [String]) async throws {
        let profile = try #require(try await StationLibrary.bundled().line(id: id))
        #expect(profile.trace.ends.map(\.station.name.japanese) == ends)
    }

    static func ratio(of leg: TraceLeg) -> Double {
        let straight = leg.points[0].meters(to: leg.points[leg.points.count - 1])
        return straight < 300 ? 1 : TraceGeometry.length(leg.points) / straight
    }

    static func dots(of run: TraceRun, sitOn stations: [StationSummary]) -> Bool {
        let near = zip(run.dots, stations).allSatisfy { $0.meters(to: $1.coordinate) <= TraceGeometry.near + 1 }
        let last = run.closing == nil ? run.dots.last : run.closing?.points.last
        let ends = run.legs.isEmpty || (run.points.first == run.dots.first && run.points.last == last)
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
