import MapKit
import UIKit

final class MapCatchUp: UIPanGestureRecognizer, UIGestureRecognizerDelegate {
    struct Grip {
        let point: CGPoint
        let place: CLLocationCoordinate2D
    }

    private var grip: Grip?
    private var owed = CGPoint.zero

    init(on map: MKMapView) {
        super.init(target: nil, action: nil)
        addTarget(self, action: #selector(track(_:)))
        delegate = self
        maximumNumberOfTouches = 1
        cancelsTouchesInView = false
        delaysTouchesEnded = false
        map.addGestureRecognizer(self)
    }

    static func on(_ map: MKMapView) -> MapCatchUp {
        let all = map.gestureRecognizers ?? []
        return all.lazy.compactMap { $0 as? MapCatchUp }.first ?? MapCatchUp(on: map)
    }

    func land(at point: CGPoint, taps: Int) {
        guard numberOfTouches == 0, let map = view as? MKMapView else { return }
        owed = .zero
        grip = taps == 1 ? Grip(point: point, place: map.convert(point, toCoordinateFrom: map)) : nil
    }

    @objc func track(_ pan: UIPanGestureRecognizer) {
        owed = pan.state == .ended ? pan.translation(in: view) : .zero
    }

    func settle() {
        if owed != .zero { DragProbe.log("PAN settle owed \(owed)") }
        defer { owed = .zero }
        guard owed != .zero, let grip, let map = view as? MKMapView else { return }
        let now = map.convert(grip.place, toPointTo: map)
        guard hypot(now.x - grip.point.x, now.y - grip.point.y) < 1 else { return }
        DragProbe.log("PAN shift \(owed)")
        let middle = map.convert(map.centerCoordinate, toPointTo: map)
        let next = CGPoint(x: middle.x - owed.x, y: middle.y - owed.y)
        map.setCenter(map.convert(next, toCoordinateFrom: map), animated: false)
    }

    func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        land(at: touch.location(in: view), taps: touch.tapCount)
        return true
    }

    func gestureRecognizer(
        _ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }
}
