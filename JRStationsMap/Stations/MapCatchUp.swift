import MapKit
import UIKit

final class MapCatchUp: UIPanGestureRecognizer, UIGestureRecognizerDelegate {
    static let slack: CGFloat = 10

    private var start: CGPoint?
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

    static func watch(_ map: MKMapView) {
        guard map.gestureRecognizers?.contains(where: { $0 is MapCatchUp }) != true else { return }
        _ = MapCatchUp(on: map)
    }

    static func lost(from start: CGPoint, to here: CGPoint) -> CGPoint {
        let travel = CGPoint(x: here.x - start.x, y: here.y - start.y)
        let length = hypot(travel.x, travel.y)
        guard length > slack else { return .zero }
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
        guard let map = view as? MKMapView else { return }
        defer { if pan.state != .changed { DragProbe.log("PAN \(pan.state.rawValue) owed \(owed) camera \(map.centerCoordinate.longitude)") } }
        switch pan.state {
        case .began: owed = start.map { Self.lost(from: $0, to: pan.location(in: map)) } ?? .zero
        case .ended: Self.shift(map, by: owed)
        default: owed = .zero
        }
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
