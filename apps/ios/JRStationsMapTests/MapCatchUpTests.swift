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

    @Test func aDragThatTheMapNeverSawStillMovesIt() {
        let moved = drag(to: CGPoint(x: 150, y: 370))
        #expect(abs(moved.x - 84) < 1)
        #expect(abs(moved.y - 112) < 1)
    }

    @Test func aDragThatTheMapFollowedIsLeftAlone() {
        let moved = drag(to: CGPoint(x: 150, y: 370), panned: CGPoint(x: 80, y: 110))
        #expect(abs(moved.x) < 1)
        #expect(abs(moved.y) < 1)
    }

    @Test(arguments: [UIGestureRecognizer.State.began, .changed, .cancelled])
    func onlyAFingerThatLiftsMovesTheMap(state: UIGestureRecognizer.State) {
        #expect(abs(drag(to: CGPoint(x: 150, y: 370), state: state).x) < 1)
    }

    @Test func aFingerThatBarelyMovedLeavesTheMapAlone() {
        #expect(abs(drag(to: CGPoint(x: 78, y: 250)).x) < 1)
    }

    @Test func theDragOfADoubleTapIsLeftToTheZoom() {
        #expect(abs(drag(to: CGPoint(x: 60, y: 400), taps: 2).y) < 1)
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

    private func drag(
        to end: CGPoint, panned: CGPoint = .zero, state: UIGestureRecognizer.State = .ended, taps: Int = 1
    ) -> CGPoint {
        let watcher = MapCatchUp(on: map)
        let before = map.convert(kyoto, toPointTo: map)
        watcher.land(at: CGPoint(x: 60, y: 250), taps: taps)
        let pan = FakePan()
        pan.now = state
        pan.offset = end
        pan.panned = panned
        watcher.track(pan)
        let after = map.convert(kyoto, toPointTo: map)
        return CGPoint(x: after.x - before.x, y: after.y - before.y)
    }
}
