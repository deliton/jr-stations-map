import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct SheetHeightTests {
    @Test func aSheetTakesAtMostThreeQuartersOfTheScreen() {
        let pull = SheetPull()
        #expect(pull.ceiling == .infinity)
        pull.full = 800
        #expect(pull.ceiling == 600)
        var limit = HeightLimit(limit: 600)
        limit.animatableData = 50
        #expect(limit.animatableData == 50)
        #expect(limit.limited(ProposedViewSize(width: 393, height: 500)).height == 450)
        #expect(limit.limited(ProposedViewSize(width: 393, height: 800)).height == 600)
        #expect(limit.limited(ProposedViewSize(width: 393, height: nil)).height == 600)
        #expect(limit.limited(ProposedViewSize(width: 393, height: 0)).height == 0)
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility3, .accessibility5], [CGFloat.zero, -150])
    func theTownFactFitsTheScreenAtEveryTextSize(size: DynamicTypeSize, travel: CGFloat) async throws {
        let fact = try #require(StationSample.selection.fact)
        let height = Box<CGFloat>(0)
        let sheet = MapAreaSheet(fact: fact, creditsOpen: true, onClose: {})
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { height.value = $0 })
            .modifier(PullableSheet(full: 600, pull: SheetPull(travel: travel), onClose: {}))
        let window = try Host.show(
            Color.clear.overlay(alignment: .bottom) { sheet }.dynamicTypeSize(size))
        try await Host.settle()
        let root = try #require(window.rootViewController?.view)
        let scroll = PlacePhotoLayoutTests.scrollViews(in: root).first
        #expect(height.value > 100 && height.value <= 450.5, "\(height.value)")
        #expect((scroll != nil) == size.isAccessibilitySize)
        if size == .accessibility5 {
            #expect(SheetPanTracker.scroll(under: scroll) === scroll)
            #expect(abs(height.value - 450) < 0.5, "\(height.value)")
        }
        window.isHidden = true
    }

    @Test func insideLongTextThePanOnlyPullsDownFromTheTop() {
        let tracker = SheetPanTracker { _ in }
        let area = UIView(frame: CGRect(x: 0, y: 0, width: 393, height: 400))
        let scroll = UIScrollView(frame: area.bounds)
        let text = UIView()
        scroll.contentSize = CGSize(width: 393, height: 900)
        scroll.addSubview(text)
        tracker.area = area
        let touch = FakeTouch()
        touch.home = text
        let pan = FakePan()
        #expect(tracker.gestureRecognizer(pan, shouldReceive: touch))
        #expect(tracker.gestureRecognizer(pan, shouldBeRequiredToFailBy: scroll.panGestureRecognizer))
        #expect(!tracker.gestureRecognizer(pan, shouldBeRequiredToFailBy: UITapGestureRecognizer()))
        pan.speed = CGPoint(x: 0, y: 500)
        #expect(tracker.gestureRecognizerShouldBegin(pan))
        pan.speed = CGPoint(x: 0, y: -500)
        #expect(!tracker.gestureRecognizerShouldBegin(pan))
        scroll.contentOffset = CGPoint(x: 0, y: 60)
        pan.speed = CGPoint(x: 0, y: 500)
        #expect(!tracker.gestureRecognizerShouldBegin(pan))
        scroll.contentSize = CGSize(width: 393, height: 300)
        #expect(tracker.gestureRecognizer(pan, shouldReceive: touch))
        #expect(tracker.gestureRecognizerShouldBegin(pan))
        #expect(!tracker.gestureRecognizer(pan, shouldBeRequiredToFailBy: scroll.panGestureRecognizer))
    }
}
