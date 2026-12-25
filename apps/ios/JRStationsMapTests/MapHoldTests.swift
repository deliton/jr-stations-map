import MapKit
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapHoldTests {
    @Test func aFingerThatRestsOnTheMapCanStillDragIt() async throws {
        let map = StationMapModel.bundled()
        let window = try Host.show(MapHomeView(map: map, store: nil) { _ in })
        for _ in 0..<40 where map.status == .loading || Self.isHeld(in: window) {
            try await Host.settle()
        }
        #expect(!Self.presses(in: window).isEmpty)
        #expect(!Self.isHeld(in: window))
        for map in MapHold.maps(in: window) {
            let watchers = (map.gestureRecognizers ?? []).filter { $0 is MapCatchUp }
            #expect(watchers.count == 1)
        }
        window.isHidden = true
    }

    @Test func onlyThePressOfOneFingerIsLetGo() {
        let map = MKMapView()
        let (one, two) = (UILongPressGestureRecognizer(), UILongPressGestureRecognizer())
        two.numberOfTouchesRequired = 2
        map.addGestureRecognizer(one)
        map.addGestureRecognizer(two)
        let anchor = UIView()
        let hold = MapHold()
        hold.anchor = anchor
        hold.letGo()
        #expect(one.isEnabled)
        let window = UIWindow()
        window.addSubview(map)
        window.addSubview(anchor)
        hold.letGo()
        #expect(!one.isEnabled)
        #expect(two.isEnabled)
    }

    static func isHeld(in window: UIWindow) -> Bool {
        presses(in: window).contains { $0.isEnabled }
    }

    static func presses(in window: UIWindow) -> [UILongPressGestureRecognizer] {
        MapHold.maps(in: window).flatMap { MapHold.presses(on: $0) }
    }
}
