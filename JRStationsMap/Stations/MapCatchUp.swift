import MapKit
import UIKit
import UIKit.UIGestureRecognizerSubclass

@MainActor
final class MapCatchUp: UIGestureRecognizer {
    static let slack: CGFloat = 10
    private var start: CGPoint?

    static func watch(_ map: MKMapView) {
        guard DragProbe.variant != "base" else { return }
        guard !(map.gestureRecognizers ?? []).contains(where: { $0 is MapCatchUp }) else { return }
        let catchUp = MapCatchUp(target: nil, action: nil)
        catchUp.cancelsTouchesInView = false
        catchUp.delaysTouchesEnded = false
        map.addGestureRecognizer(catchUp)
        for view in [map as UIView] + map.subviews {
            for pan in view.gestureRecognizers ?? [] where String(describing: type(of: pan)) == "MKPanGestureRecognizer" {
                pan.addTarget(catchUp, action: #selector(track))
            }
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        start = event.allTouches?.count == 1 ? touches.first?.location(in: nil) : nil
        state = .failed
    }

    @objc func track(_ any: UIGestureRecognizer) {
        guard let pan = any as? UIPanGestureRecognizer, let map = view as? MKMapView else { return }
        let here = pan.location(in: nil)
        let shift = pan.translation(in: nil)
        if pan.state == .began, let start {
            let travel = CGPoint(x: here.x - start.x, y: here.y - start.y)
            let length = hypot(travel.x, travel.y)
            DragProbe.log("PAN began travel \(Int(travel.x)) translation \(Int(shift.x)) camera \(map.centerCoordinate.longitude)")
            guard length > Self.slack * 2 else { return }
            let part = 1 - Self.slack / length
            let lost = CGPoint(x: travel.x * part, y: travel.y * part)
            if DragProbe.variant == "translation" {
                pan.setTranslation(CGPoint(x: shift.x + lost.x, y: shift.y + lost.y), in: nil)
            } else {
                let middle = map.convert(map.centerCoordinate, toPointTo: map)
                let next = CGPoint(x: middle.x - lost.x, y: middle.y - lost.y)
                map.setCenter(map.convert(next, toCoordinateFrom: map), animated: false)
            }
            DragProbe.log("PAN gave back \(Int(lost.x)) camera \(map.centerCoordinate.longitude)")
        } else {
            DragProbe.log("PAN \(pan.state.rawValue) translation \(Int(shift.x)) at \(Int(here.x)) camera \(map.centerCoordinate.longitude)")
        }
    }
}
