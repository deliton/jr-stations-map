import MapKit
import SwiftUI

@MainActor
final class MapHold {
    weak var anchor: UIView?

    func letGo() {
        guard let window = anchor?.window else { return }
        for press in Self.maps(in: window).flatMap({ Self.presses(on: $0) }) {
            press.isEnabled = false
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
