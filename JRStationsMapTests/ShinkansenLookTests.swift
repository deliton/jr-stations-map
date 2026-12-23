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
        #expect(abs(ShinkansenWind.period - 520 * ShinkansenLook.unit) < 0.001)
        #expect(ShinkansenWind.pattern.count.isMultiple(of: 2))
    }

    @Test func theWindIsThinnerThanTheLineAndOutsideItsCasing() {
        let near = ShinkansenWind.offset - ShinkansenWind.width / 2
        #expect(ShinkansenWind.width < ShinkansenLook.core / 3)
        #expect(near > ShinkansenLook.casing / 2)
    }

    @Test func silverGoesFromDullToWhite() {
        #expect(ShinkansenSilver.channels(0) == ShinkansenSilver.dull)
        #expect(ShinkansenSilver.channels(ShinkansenSilver.turn) == ShinkansenSilver.silver)
        #expect(ShinkansenSilver.channels(1) == ShinkansenSilver.white)
        #expect(ShinkansenSilver.tone(-1) == ShinkansenSilver.tone(0))
    }

    @MainActor
    @Test func theAnimationsLoopUntilTheyAreRemoved() throws {
        let strand = ShinkansenStrand()
        strand.move(at: .running, since: 5)
        let flow = try #require(strand.wind.animation(forKey: ShinkansenStrand.key) as? CABasicAnimation)
        #expect(flow.repeatCount == .infinity)
        #expect(!flow.isRemovedOnCompletion)
        #expect(flow.beginTime == 5)
        #expect(flow.fromValue as? Double == ShinkansenWind.period)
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
