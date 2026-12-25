import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct SheetPullTests {
    final class Calls {
        var opened = 0
        var closed = 0
    }

    let calls = Calls()

    var actions: SheetActions {
        SheetActions(open: { [calls] in calls.opened += 1 }, close: { [calls] in calls.closed += 1 })
    }

    static func pull(travel: CGFloat = 0) -> SheetPull {
        let pull = SheetPull(travel: travel)
        pull.rest = 210
        pull.full = 810
        return pull
    }

    @Test func distanceOrSpeedDecides() {
        let pull = Self.pull()
        let outcomes: [SheetRelease: [CGPoint]] = [
            .open: [Self.end(200, 0), Self.end(600, 0), Self.end(30, 800), Self.end(300, -399)],
            .close: [Self.end(-70, 0), Self.end(-30, -800), Self.end(-150, 399)],
            .rest: [
                Self.end(0, 0), Self.end(199, 0), Self.end(30, 799), Self.end(20, 2000), Self.end(300, -400),
                Self.end(-69, 0), Self.end(-30, -799), Self.end(-20, -2000), Self.end(-150, 400),
            ],
        ]
        for (expected, ends) in outcomes {
            for end in ends {
                #expect(pull.release(at: end.x, speed: end.y) == expected, "\(end)")
            }
        }
    }

    static func end(_ distance: CGFloat, _ speed: CGFloat) -> CGPoint {
        CGPoint(x: distance, y: speed)
    }

    @Test func thePointsFitShortAndTallSheets() {
        let pull = Self.pull()
        #expect(pull.room == 600)
        pull.rest = 900
        #expect(pull.room == 0)
        #expect(pull.openPoint == 60)
        #expect(pull.closePoint == 120)
        pull.rest = 60
        #expect(pull.closePoint == 40)
    }

    @Test func theSheetFollowsTheFingerWithinTheScreen() {
        let pull = Self.pull()
        pull.follow(.moved(90), actions: actions, reduceMotion: false)
        #expect([pull.lift, pull.drop, pull.reveal, pull.radius] == [90, 0, 0, 24])
        pull.follow(.moved(280), actions: actions, reduceMotion: false)
        #expect([pull.lift, pull.reveal, pull.radius] == [280, 0.5, 24])
        pull.follow(.moved(5000), actions: actions, reduceMotion: false)
        #expect([pull.lift, pull.reveal, pull.radius] == [600, 1, 0])
        pull.follow(.moved(-50), actions: actions, reduceMotion: false)
        #expect([pull.lift, pull.drop, pull.radius] == [0, 50, 24])
        pull.follow(.moved(-5000), actions: actions, reduceMotion: false)
        #expect(pull.drop == 210)
        #expect(calls.opened + calls.closed == 0)
    }

    @Test func aShortPullOrACancelledOneGoesBack() {
        let pull = Self.pull()
        for drag in [SheetDrag.ended(120, speed: 0), .ended(-40, speed: 0), .cancelled] {
            pull.follow(.moved(120), actions: actions, reduceMotion: false)
            #expect(pull.travel == 120)
            pull.follow(drag, actions: actions, reduceMotion: false)
            #expect(pull.travel == 0)
        }
        #expect(calls.opened + calls.closed == 0)
    }

    @Test func pullingDownClosesOnce() {
        let pull = Self.pull()
        pull.follow(.moved(-100), actions: actions, reduceMotion: false)
        pull.follow(.ended(-100, speed: 0), actions: actions, reduceMotion: false)
        #expect(calls.closed == 1)
        #expect(calls.opened == 0)
        #expect(pull.drop == 100)
    }

    @Test func pullingUpFillsTheScreenAndThenOpensOnce() async throws {
        let pull = Self.pull()
        let sheet = Color.clear.frame(height: 210)
            .modifier(PullableSheet(full: 810, pull: pull, onOpen: actions.open, onClose: actions.close))
        let window = try Host.show(sheet)
        try await Host.settle()
        pull.follow(.moved(260), actions: actions, reduceMotion: false)
        try await Host.settle()
        pull.follow(.ended(260, speed: 0), actions: actions, reduceMotion: false)
        #expect(pull.isOpening)
        #expect(pull.lift == pull.room)
        pull.follow(.moved(-100), actions: actions, reduceMotion: false)
        #expect(pull.lift == pull.room)
        for _ in 0..<10 where calls.opened == 0 {
            try await Host.settle()
        }
        #expect(calls.opened == 1)
        #expect(calls.closed == 0)
        pull.reset()
        #expect(pull.travel == 0)
        #expect(!pull.isOpening)
        window.isHidden = true
    }

    @Test func reduceMotionOpensWithoutFillingTheScreen() {
        let pull = Self.pull()
        pull.follow(.moved(260), actions: actions, reduceMotion: true)
        pull.follow(.ended(260, speed: 0), actions: actions, reduceMotion: true)
        #expect(calls.opened == 1)
        #expect(pull.lift == 260)
    }

    @Test func aSheetWithNothingToOpenOnlyGoesDown() {
        let pull = Self.pull()
        let closing = SheetActions(open: nil, close: { [calls] in calls.closed += 1 })
        pull.follow(.moved(260), actions: closing, reduceMotion: false)
        #expect(pull.lift == 0)
        pull.follow(.ended(260, speed: 0), actions: closing, reduceMotion: false)
        #expect(!pull.isOpening)
        pull.follow(.moved(-80), actions: closing, reduceMotion: false)
        #expect(pull.drop == 80)
        pull.follow(.ended(-80, speed: 0), actions: closing, reduceMotion: false)
        #expect(calls.closed == 1)
    }

    @Test func theSheetPassesItsDragsOn() {
        let sheet = PullableSheet(full: 810, pull: Self.pull(), onOpen: actions.open, onClose: actions.close)
        sheet.follow(.ended(-150, speed: 0))
        #expect(calls.closed == 1)
        let open = PullableSheet.atOnce { [calls] in calls.opened += 1 }
        open()
        #expect(calls.opened == 1)
    }

    @Test func theScreenWatchesForPullsOnlyWhileTheSheetIsThere() async throws {
        let sheet = Color.clear.frame(height: 210)
            .modifier(PullableSheet(full: 810, pull: Self.pull(), onOpen: actions.open, onClose: actions.close))
        let window = try Host.show(sheet)
        try await Host.settle()
        let screen = try #require(window.rootViewController?.view)
        let area = try #require(Self.areas(in: screen).first)
        #expect(area.pan.view === screen)
        #expect(area.pan.delegate is SheetPanTracker)
        #expect(area.bounds.height >= 210)
        window.rootViewController = nil
        window.isHidden = true
        try await Host.settle()
        #expect(area.pan.view == nil)
    }

    static func areas(in view: UIView) -> [SheetPanArea] {
        let own = (view as? SheetPanArea).map { [$0] } ?? []
        return own + view.subviews.flatMap { areas(in: $0) }
    }

    @Test func theHandleDeselectsForVoiceOver() async throws {
        let sheet = MapStationSheet(selection: StationSample.nearby, onOpen: { _ in }, onDeselect: actions.close)
        let handle = try #require(sheet.handle)
        #expect(handle.identifier == "map.sheet.deselect")
        handle.action()
        #expect(calls.closed == 1)
        #expect(MapStationSheet(selection: StationSample.nearby) { _ in }.handle == nil)
        let window = try Host.show(sheet)
        try await Host.settle()
        window.isHidden = true
    }
}

extension SheetPullTests {
    @Test func thePanReportsUpwardTravelAndIgnoresSidewaysOnes() {
        var drags: [SheetDrag] = []
        let tracker = SheetPanTracker { drags.append($0) }
        let pan = FakePan()
        pan.offset = CGPoint(x: 3, y: -40)
        pan.speed = CGPoint(x: 10, y: -900)
        for state in [UIGestureRecognizer.State.began, .changed, .ended, .cancelled] {
            pan.now = state
            tracker.track(pan)
        }
        #expect(drags == [.moved(30), .ended(30, speed: 900), .cancelled])
        #expect(tracker.gestureRecognizerShouldBegin(pan))
        pan.speed = CGPoint(x: -500, y: 90)
        #expect(!tracker.gestureRecognizerShouldBegin(pan))
        #expect(!tracker.gestureRecognizerShouldBegin(UITapGestureRecognizer()))
    }

    @Test(arguments: [(-6.0, 34.0), (-10, 30), (-40, 30), (10, 50)])
    func aPullThatIsNoticedLateKeepsItsTravel(noticed: Double, travel: Double) {
        var drags: [SheetDrag] = []
        let tracker = SheetPanTracker { drags.append($0) }
        let area = UIView(frame: CGRect(x: 0, y: 0, width: 393, height: 210))
        tracker.area = area
        let touch = FakeTouch()
        touch.spot = CGPoint(x: 0, y: 100)
        let pan = FakePan()
        #expect(tracker.gestureRecognizer(pan, shouldReceive: touch))
        pan.now = .began
        pan.offset = CGPoint(x: 0, y: 100 + noticed)
        tracker.track(pan)
        pan.touches = 1
        touch.spot = CGPoint(x: 0, y: 200)
        #expect(tracker.gestureRecognizer(pan, shouldReceive: touch))
        pan.now = .ended
        pan.offset = CGPoint(x: 0, y: 60)
        tracker.track(pan)
        #expect(drags == [.ended(travel, speed: 0)])
    }

    @Test func thePanTakesOnlyTheTouchesOnTheSheet() {
        let tracker = SheetPanTracker { _ in }
        let touch = FakeTouch()
        touch.spot = CGPoint(x: 100, y: 20)
        #expect(!tracker.gestureRecognizer(FakePan(), shouldReceive: touch))
        let area = UIView(frame: CGRect(x: 0, y: 500, width: 393, height: 210))
        tracker.area = area
        #expect(tracker.gestureRecognizer(FakePan(), shouldReceive: touch))
        touch.spot = CGPoint(x: 100, y: -1)
        #expect(!tracker.gestureRecognizer(FakePan(), shouldReceive: touch))
    }
}

final class FakePan: UIPanGestureRecognizer {
    var now = UIGestureRecognizer.State.possible
    var offset = CGPoint.zero
    var speed = CGPoint.zero
    var panned = CGPoint.zero
    var touches = 0

    override var numberOfTouches: Int { touches }

    override var state: UIGestureRecognizer.State {
        get { now }
        set { now = newValue }
    }

    override func location(in view: UIView?) -> CGPoint { offset }

    override func translation(in view: UIView?) -> CGPoint { panned }

    override func velocity(in view: UIView?) -> CGPoint { speed }
}

final class FakeTouch: UITouch {
    var spot = CGPoint.zero
    var home: UIView?

    override var view: UIView? { home }

    override func location(in view: UIView?) -> CGPoint { spot }
}
