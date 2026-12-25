import MapKit
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapCatchUpTests {
    let map = MKMapView(frame: CGRect(x: 0, y: 0, width: 390, height: 700))
    let kyoto = CLLocationCoordinate2D(latitude: 34.9858, longitude: 135.7588)

    init() {
        map.region = MKCoordinateRegion(center: kyoto, latitudinalMeters: 8000, longitudinalMeters: 8000)
    }

    @Test func aDragThatIsNoticedAfterItsLastMoveStillMovesTheMap() {
        let moved = drag([.began, .ended], to: CGPoint(x: 150, y: 370))
        #expect(abs(moved.x - 84) < 1)
        #expect(abs(moved.y - 112) < 1)
    }

    @Test(arguments: [UIGestureRecognizer.State.changed, .cancelled])
    func aDragThatTheMapFollowsOrLosesToTheSystemIsLeftAlone(next: UIGestureRecognizer.State) {
        let moved = drag([.began, next, .ended], to: CGPoint(x: 150, y: 370))
        #expect(abs(moved.x) < 1)
        #expect(abs(moved.y) < 1)
    }

    @Test func theDragOfADoubleTapIsLeftToTheZoom() {
        let moved = drag([.began, .ended], to: CGPoint(x: 60, y: 400), taps: 2)
        #expect(abs(moved.y) < 1)
    }

    @Test func theMapIsWatchedOnceAndKeepsItsOwnGestures() throws {
        MapCatchUp.watch(map)
        MapCatchUp.watch(map)
        let watchers = (map.gestureRecognizers ?? []).compactMap { $0 as? MapCatchUp }
        #expect(watchers.count == 1)
        let watcher = try #require(watchers.first)
        #expect(!watcher.cancelsTouchesInView)
        #expect(watcher.gestureRecognizer(watcher, shouldRecognizeSimultaneouslyWith: UITapGestureRecognizer()))
        let touch = FakeTouch()
        touch.spot = CGPoint(x: 60, y: 250)
        #expect(watcher.gestureRecognizer(watcher, shouldReceive: touch))
    }

    private func drag(_ states: [UIGestureRecognizer.State], to end: CGPoint, taps: Int = 1) -> CGPoint {
        let watcher = MapCatchUp(on: map)
        let before = map.convert(kyoto, toPointTo: map)
        watcher.land(at: CGPoint(x: 60, y: 250), taps: taps)
        for state in states {
            watcher.track(Self.pan(state, at: end))
        }
        let after = map.convert(kyoto, toPointTo: map)
        return CGPoint(x: after.x - before.x, y: after.y - before.y)
    }

    private static func pan(_ state: UIGestureRecognizer.State, at point: CGPoint) -> FakePan {
        let pan = FakePan()
        pan.now = state
        pan.offset = point
        return pan
    }
}
