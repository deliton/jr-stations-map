import MapKit
import UIKit

final class MapCatchUp: UIPanGestureRecognizer, UIGestureRecognizerDelegate {
    static let slack: CGFloat = 10

    private var start: CGPoint?

    init(on map: MKMapView) {
        super.init(target: nil, action: nil)
        addTarget(self, action: #selector(track(_:)))
        delegate = self
        maximumNumberOfTouches = 1
        cancelsTouchesInView = false
        delaysTouchesEnded = false
        map.addGestureRecognizer(self)
    }

    static func watch(_ map: MKMapView) {
        guard map.gestureRecognizers?.contains(where: { $0 is MapCatchUp }) != true else { return }
        _ = MapCatchUp(on: map)
    }

    static func lost(from start: CGPoint, to end: CGPoint, panned: CGPoint) -> CGPoint {
        let travel = CGPoint(x: end.x - start.x, y: end.y - start.y)
        let length = hypot(travel.x, travel.y)
        guard length > slack * 2, hypot(panned.x, panned.y) < slack else { return .zero }
        let part = 1 - slack / length
        return CGPoint(x: travel.x * part, y: travel.y * part)
    }

    static func shift(_ map: MKMapView, by lost: CGPoint) {
        guard lost != .zero else { return }
        let middle = map.convert(map.centerCoordinate, toPointTo: map)
        let next = CGPoint(x: middle.x - lost.x, y: middle.y - lost.y)
        map.setCenter(map.convert(next, toCoordinateFrom: map), animated: false)
    }

    func land(at point: CGPoint, taps: Int) {
        guard numberOfTouches == 0 else { return }
        start = taps == 1 ? point : nil
    }

    @objc func track(_ pan: UIPanGestureRecognizer) {
        if pan.state != .changed, let map = view as? MKMapView { DragProbe.log("PAN \(pan.state.rawValue) start \(String(describing: start)) at \(pan.location(in: map)) panned \(pan.translation(in: map)) camera \(map.centerCoordinate.longitude)") }
        guard pan.state == .ended, let start, let map = view as? MKMapView else { return }
        Self.shift(map, by: Self.lost(from: start, to: pan.location(in: map), panned: pan.translation(in: map)))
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
