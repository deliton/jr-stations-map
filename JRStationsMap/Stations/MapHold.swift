import MapKit
import SwiftUI

@MainActor
final class MapHold {
    weak var anchor: UIView?

    func letGo() {
        guard let window = anchor?.window else { return }
        DragProbe.log("LETGO")
        for map in Self.maps(in: window) {
            Self.release(map)
            MapCatchUp.watch(map)
            guard DragProbe.variant == "touch" else { continue }
            guard !(map.gestureRecognizers ?? []).contains(where: { $0 is TouchWatch }) else { continue }
            map.addGestureRecognizer(TouchWatch { [weak map] in if let map { Self.release(map) } })
        }
    }

    static func release(_ map: MKMapView) {
        for press in presses(on: map) {
            if DragProbe.variant == "duration" {
                press.minimumPressDuration = 86400
            } else {
                press.isEnabled = false
            }
        }
    }

    static func maps(in view: UIView) -> [MKMapView] {
        let own = (view as? MKMapView).map { [$0] } ?? []
        return own + view.subviews.flatMap { maps(in: $0) }
    }

    static func presses(on map: MKMapView) -> [UILongPressGestureRecognizer] {
        ([map] + map.subviews)
            .flatMap { $0.gestureRecognizers ?? [] }
            .compactMap { $0 as? UILongPressGestureRecognizer }
            .filter { $0.numberOfTouchesRequired == 1 }
    }
}

struct MapHoldAnchor: UIViewRepresentable {
    let hold: MapHold

    func makeUIView(context: Context) -> UIView {
        let anchor = UIView()
        anchor.isUserInteractionEnabled = false
        hold.anchor = anchor
        return anchor
    }

    func updateUIView(_ anchor: UIView, context: Context) {}
}
