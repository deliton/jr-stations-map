import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct PagePinTests {
    @Test func aPageThatNeverPlacesTheLineKeepsItsPosition() async {
        let pin = PagePin()
        await pin.align("line", to: 300)
        #expect(pin.stretch == 0)
        #expect(pin.filler == 0)
        #expect(!pin.claimLanding(of: "other"))
        #expect(pin.claimLanding(of: "line"))
        #expect(!pin.claimLanding(of: "line"))
    }

    @Test func aPageThatDoesNotFollowTheScrollStopsTrying() async {
        let pin = PagePin()
        pin.tops["line"] = 300
        await pin.align("line", to: 100)
        #expect(pin.filler == 200)
        if #available(iOS 26.0, *) {
            #expect(pin.scroll.y == CGFloat(200 * PagePin.patience))
        }
    }

    @Test func thePlanStretchesThePhotoOrFillsTheEndWhenThePageIsShort() {
        let heights = PageHeights(content: 1000, view: 800)
        let down = PinPlan(gap: 150, heights: heights)
        #expect(down.offset == 150)
        #expect(down.stretch == 0)
        #expect(down.filler == 0)
        #expect(PinPlan(gap: 350, heights: heights).filler == 150)
        let short = PinPlan(gap: -90, heights: heights)
        #expect(short.offset == 0)
        #expect(short.stretch == 90)
        #expect(short.filler == 0)
    }
}
