import CoreGraphics
import SwiftUI
import Testing

@testable import JRStationsMap

struct TraceCurveTests {
    private func points(_ pairs: [(Double, Double)]) -> [CGPoint] {
        pairs.map { CGPoint(x: $0.0, y: $0.1) }
    }

    @Test func simplifyingKeepsCornersAndDropsTheRest() {
        let corners = points([(0, 0), (10, 0.1), (20, 0), (20, 20)])
        #expect(TraceCurve.simplified(corners, tolerance: 0.5) == [corners[0], corners[2], corners[3]])
        #expect(TraceCurve.simplified(Array(corners.prefix(2)), tolerance: 0.5) == Array(corners.prefix(2)))
        let closed = [CGPoint.zero, CGPoint(x: 10, y: 0), .zero]
        #expect(TraceCurve.simplified(closed, tolerance: 0.5) == closed)
    }

    @Test func pointsOnTopOfEachOtherAreMerged() {
        let points = [CGPoint.zero, CGPoint(x: 0.1, y: 0), CGPoint(x: 5, y: 0)]
        #expect(TraceCurve.distinct(points, gap: 0.2) == [points[0], points[2]])
    }

    @Test func samplesAreSpreadAlongEverySegment() {
        let samples = TraceCurve.samples(along: [.zero, CGPoint(x: 9, y: 0), CGPoint(x: 9, y: 1)], every: 3)
        #expect(samples == [.zero, CGPoint(x: 3, y: 0), CGPoint(x: 6, y: 0), CGPoint(x: 9, y: 0)])
    }

    @Test func theCurvePassesThroughEveryPointWithoutStraying() {
        let corners = points([(0, 0), (10, 10), (20, 0), (30, 10)])
        var stops: [CGPoint] = []
        func note(_ element: Path.Element) {
            switch element {
            case .move(let point), .line(let point): stops.append(point)
            case .curve(let point, _, _), .quadCurve(let point, _): stops.append(point)
            case .closeSubpath: break
            }
        }
        TraceCurve.path(through: corners).forEach(note)
        #expect(stops == corners)
        let bounds = TraceCurve.path(through: corners).boundingRect
        #expect(CGRect(x: -2, y: -2, width: 34, height: 14).contains(bounds))
        #expect(!TraceCurve.path(through: Array(corners.prefix(2))).isEmpty)
        #expect(TraceCurve.path(through: []).isEmpty)
    }

    @Test func aStraightRunStaysStraight() {
        let points = (0..<4).map { CGPoint(x: Double($0) * 10, y: 0) }
        let bend = TraceCurve.controls(points)
        #expect(abs(bend.first.y) < 0.001 && abs(bend.second.y) < 0.001)
        #expect(bend.first.x > 10 && bend.second.x < 20)
    }
}

struct TraceLabelsTests {
    let size = CGSize(width: 300, height: 170)
    let text = CGSize(width: 60, height: 16)

    private func ring(_ across: CGFloat, _ down: CGFloat) -> CGRect {
        CGRect(x: across - 6, y: down - 6, width: 12, height: 12)
    }

    @Test func aFreeEndHasItsNameOnTheRight() throws {
        let labels = TraceLabels(size: size, line: [], rings: [ring(100, 80)])
        let box = try #require(labels.place([(size: text, isMain: true)])[0])
        #expect(box.minX == 110)
        #expect(box.midY == 80)
    }

    @Test func aNameMovesAwayFromTheLineAndTheEdge() throws {
        let line = TraceCurve.samples(along: [CGPoint(x: 100, y: 80), CGPoint(x: 290, y: 80)], every: 3)
        let labels = TraceLabels(size: size, line: line, rings: [ring(100, 80), ring(290, 80)])
        let boxes = labels.place([(size: text, isMain: true), (size: text, isMain: true)])
        let first = try #require(boxes[0])
        let last = try #require(boxes[1])
        #expect(first.maxX < 100)
        #expect(last.maxX <= 292 && (last.maxY < 80 || last.minY > 80))
        #expect(!first.intersects(last))
    }

    @Test func aBranchNameWithoutRoomIsLeftOut() {
        let line = (0..<300).flatMap { column in
            (0..<34).map { row in CGPoint(x: Double(column), y: Double(row) * 5) }
        }
        let labels = TraceLabels(size: size, line: line, rings: [ring(100, 80), ring(200, 80)])
        let boxes = labels.place([(size: text, isMain: true), (size: text, isMain: false)])
        #expect(boxes[0] != nil)
        #expect(boxes[1] == nil)
    }
}

struct TraceSketchTests {
    private func sketch(_ trace: LineTrace) throws -> TraceSketch {
        TraceSketch(trace: trace, frame: TraceFrame(area: try #require(trace.area), width: 361))
    }

    @Test func everyStationOfTheNaraLineIsABeadSmallerThanTheLine() throws {
        let nara = try sketch(LineSample.nara.trace)
        #expect(nara.dots.count == 21)
        let radius = try #require(nara.dotRadius)
        #expect(radius * 2 < TraceSketch.lineWidth)
        #expect(nara.marks.map(\.name.english) == ["Kyōto Station", "Nara Station"])
        #expect(!nara.nearby.isEmpty)
        let line = nara.paths.flatMap { TraceCurve.samples(along: $0, every: 1) }
        let gaps = nara.dots.map { dot in line.map { TraceCurve.distance($0, dot) }.min() ?? .infinity }
        #expect(gaps.allSatisfy { $0 < 1.5 })
    }

    @Test func beadsAreLeftOutWhenTheyWouldTouch() throws {
        let crowded = (0..<150).map { TracePlannerChainTests.station("\($0)", Double($0) * 1_000) }
        let run = TracePlanner.run(crowded, own: []) { _, _ in [] }
        #expect(try sketch(LineTrace(runs: [run])).dotRadius == nil)
        #expect(try sketch(LineTrace(runs: [TracePlanner.run([crowded[0]], own: []) { _, _ in [] }])).dotRadius == nil)
    }

    @Test func aBranchThatEndsOnTheMainLineHasNoMark() throws {
        let stations = [0.0, 10_000, 20_000].map { TracePlannerChainTests.station("\($0)", $0) }
        let runs = [stations, [stations[1], TracePlannerChainTests.station("near", 10_000, 300)]]
        let trace = LineTrace(runs: runs.map { TracePlanner.run($0, own: []) { _, _ in [] } })
        #expect(trace.ends.count == 3)
        #expect(try sketch(trace).marks.count == 2)
    }

    @Test func aLineWithoutStationsDrawsNothing() throws {
        let area = try #require(LineSample.nara.trace.area)
        let empty = TraceSketch(trace: LineTrace(), frame: TraceFrame(area: area, width: 361))
        #expect(empty.paths.isEmpty && empty.dots.isEmpty && empty.marks.isEmpty)
        #expect(empty.dotRadius == nil)
    }
}

struct TraceColorTests {
    @Test func darkLinesAreLightenedUntilTheyShowOnTheCard() throws {
        let shinkansen = try #require(SRGB(hex: "0000CD"))
        let readable = LineColor.readable(shinkansen)
        #expect(shinkansen.contrast(with: LineColor.mapBackground) < 2)
        #expect(readable.contrast(with: LineColor.mapBackground) >= LineColor.mapContrast)
        #expect(readable.blue > readable.red)
        let darkest = LineColor.readable(LineColor.mapBackground)
        #expect(darkest.contrast(with: LineColor.mapBackground) >= LineColor.mapContrast)
    }

    @Test func linesThatAlreadyShowKeepTheirColor() throws {
        let nara = try #require(SRGB(hex: "B67C2B"))
        #expect(LineColor.readable(nara) == nara)
        #expect(LineColor.onMap("B67C2B") == nara.color)
        #expect(LineColor.onMap(nil) == LineColor.fallback)
    }

    @Test func beadsAreDarkOnlyOnLinesTooPaleForWhite() {
        for pale in ["FFFF00", "FFD700", "FFCC00", "FFC0CB"] {
            #expect(LineColor.beadOnMap(pale) == LineColor.mapBackground.color)
        }
        for strong in ["B67C2B", "0000CD", "9ACD32", "FFA500"] {
            #expect(LineColor.beadOnMap(strong) == .white)
        }
        #expect(LineColor.beadOnMap(nil) == .white)
    }

    @Test func theCardIsTheColorTheContrastIsMeasuredAgainst() {
        let card = Color(.mapBg).resolve(in: EnvironmentValues())
        let expected = LineColor.mapBackground
        #expect(abs(Double(card.red) - expected.red) < 0.01)
        #expect(abs(Double(card.green) - expected.green) < 0.01)
        #expect(abs(Double(card.blue) - expected.blue) < 0.01)
    }
}
