import SwiftUI
import Testing

@testable import JRStationsMap

struct ShinkansenLookTests {
    @Test func stackedStrokesFadeLikeTheBlurInTheDesign() {
        let strokes = SoftStroke.blurred(width: 16, blur: 5, opacity: 0.55, steps: 12)
        for distance in stride(from: 0.5, to: 18, by: 2.5) {
            let seen = strokes.filter { $0.width / 2 > distance }.reduce(1.0) { $0 * (1 - $1.opacity) }
            let edge = SoftStroke.normal((distance + 8) / 5) - SoftStroke.normal((distance - 8) / 5)
            #expect(abs(1 - seen - 0.55 * edge) < 0.06, "\(distance) points from the line")
        }
        #expect(ShinkansenLook.glow.count == 3)
        #expect(ShinkansenLook.glow.allSatisfy { $0.opacity > 0 && $0.opacity < 0.55 })
    }

    @Test func theWindRepeatsWithoutAJump() {
        for (streak, units) in zip(ShinkansenLook.wind, [400.0, 470, 450]) {
            #expect(abs(streak.period - units * ShinkansenLook.unit) < 0.001)
            #expect(streak.pattern.count.isMultiple(of: 2))
        }
        #expect(ShinkansenLook.wind.map(\.seconds) == [0.8, 1.1, 1.5])
    }

    @Test func silverGoesFromDullToWhite() {
        #expect(ShinkansenSilver.channels(0) == ShinkansenSilver.dull)
        #expect(ShinkansenSilver.channels(ShinkansenSilver.turn) == ShinkansenSilver.silver)
        #expect(ShinkansenSilver.channels(1) == ShinkansenSilver.white)
        #expect(ShinkansenSilver.tone(-1) == ShinkansenSilver.tone(0))
    }

    @Test(arguments: ShinkansenLook.beams.indices, [40.0, 413, 1200])
    func theLightEntersAtOneEndLeavesAtTheOtherAndRests(index: Int, distance: Double) {
        let run = ShinkansenRun(beam: ShinkansenLook.beams[index], distance: distance)
        #expect(Self.lit(run, at: 0) < 0.001)
        #expect(Self.lit(run, at: 0.31) > 0)
        #expect(Self.lit(run, at: ShinkansenLook.runShare) < 0.001)
        #expect(Self.lit(run, at: 1) < 0.001)
        #expect(run.phase(at: 1) > 0)
    }

    static func lit(_ run: ShinkansenRun, at cycle: Double) -> Double {
        let phase = run.phase(at: cycle)
        return (0...3).reduce(0) { total, turn in
            let start = Double(turn) * run.period - phase
            return total + max(0, min(run.distance, start + run.length) - max(0, start))
        }
    }

    @MainActor
    @Test func theAnimationsLoopUntilTheyAreRemoved() {
        let run = ShinkansenRun(beam: ShinkansenLook.beams[0], distance: 400).animation(from: 5)
        #expect(run.repeatCount == .infinity)
        #expect(!run.isRemovedOnCompletion)
        #expect(run.beginTime == 5)
        #expect(run.values?.count == run.keyTimes?.count)
        #expect(run.timingFunctions?.count == 2)
        #expect(ShinkansenPulseView.pulse(delay: 1).duration == ShinkansenPulseView.seconds)
    }

    @Test func theLineThinsOnlyFarOut() {
        #expect(LineWeight.close.expressStroke.lineWidth == 4)
        #expect(LineWeight.close.expressCasing.lineWidth == 9)
        #expect(LineWeight(line: LineWeight.opening.line).expressStroke.lineWidth == 4)
        #expect(LineWeight(line: LineWeight.thinnest).expressStroke.lineWidth == 3)
    }

    @Test func theTagSitsAgainstTheEdgeOfItsStation() {
        let hub = ShinkansenTag.box(radius: Size.hub / 2)
        #expect(hub.minX == 5)
        #expect(hub.maxY == -14)
        let dot = ShinkansenTag.box(radius: Size.hub / 4)
        #expect(dot.minX == 2.5)
        #expect(dot.maxY == -7)
        let left = ShinkansenTag.box(radius: Size.hub / 2, on: .left)
        #expect(left.maxX == -hub.minX)
        #expect(left.size == hub.size)
        #expect(left.minY == hub.minY)
    }

    @MainActor
    @Test func theShinkansenIsTheWhiteSliceOfTheRing() {
        #expect(InterchangeHub.ringColors(for: [.kyoto, .shinkansen]) == [RailLine.kyoto.color, Color(.onColored)])
    }
}
