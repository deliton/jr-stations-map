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

    @Test func aDragThatTheMapMissedMovesItOnce() {
        let watcher = MapCatchUp.on(map)
        let start = spot
        drag(watcher, by: CGPoint(x: 80, y: 110))
        #expect(abs(spot.x - start.x) < 1)
        watcher.settle()
        #expect(abs(spot.x - start.x - 80) < 1)
        #expect(abs(spot.y - start.y - 110) < 1)
        watcher.settle()
        #expect(abs(spot.x - start.x - 80) < 1)
    }

    @Test func aDragThatTheMapFollowedIsLeftAlone() {
        let watcher = MapCatchUp.on(map)
        drag(watcher, by: CGPoint(x: 80, y: 110))
        let middle = CGPoint(x: map.bounds.midX - 80, y: map.bounds.midY - 110)
        map.setCenter(map.convert(middle, toCoordinateFrom: map), animated: false)
        let followed = spot
        watcher.settle()
        #expect(abs(spot.x - followed.x) < 1)
        #expect(abs(spot.y - followed.y) < 1)
    }

    @Test(arguments: [UIGestureRecognizer.State.began, .changed, .cancelled])
    func onlyAFingerThatLiftsMovesTheMap(state: UIGestureRecognizer.State) {
        #expect(abs(travel(by: CGPoint(x: 80, y: 0), state: state).x) < 1)
    }

    @Test func theDragOfADoubleTapIsLeftToTheZoom() {
        #expect(abs(travel(by: CGPoint(x: 0, y: 150), taps: 2).y) < 1)
    }

    @Test func aNewTouchForgetsTheDragBefore() {
        let watcher = MapCatchUp.on(map)
        let start = spot
        drag(watcher, by: CGPoint(x: 80, y: 0))
        watcher.land(at: CGPoint(x: 200, y: 300), taps: 1)
        watcher.settle()
        #expect(abs(spot.x - start.x) < 1)
    }

    @Test func aMapHasOneCatchUpThatBlocksNoGesture() {
        let watcher = MapCatchUp.on(map)
        #expect(MapCatchUp.on(map) === watcher)
        #expect(!watcher.cancelsTouchesInView)
        #expect(watcher.gestureRecognizer(watcher, shouldRecognizeSimultaneouslyWith: UITapGestureRecognizer()))
        let touch = FakeTouch()
        touch.spot = CGPoint(x: 60, y: 250)
        #expect(watcher.gestureRecognizer(watcher, shouldReceive: touch))
    }

    private var spot: CGPoint {
        map.convert(kyoto, toPointTo: map)
    }

    private func travel(by shift: CGPoint, state: UIGestureRecognizer.State = .ended, taps: Int = 1) -> CGPoint {
        let watcher = MapCatchUp.on(map)
        let start = spot
        drag(watcher, by: shift, state: state, taps: taps)
        watcher.settle()
        return CGPoint(x: spot.x - start.x, y: spot.y - start.y)
    }

    private func drag(
        _ watcher: MapCatchUp, by shift: CGPoint, state: UIGestureRecognizer.State = .ended, taps: Int = 1
    ) {
        watcher.land(at: CGPoint(x: 60, y: 250), taps: taps)
        let pan = FakePan()
        pan.now = state
        pan.panned = shift
        watcher.track(pan)
    }
}
