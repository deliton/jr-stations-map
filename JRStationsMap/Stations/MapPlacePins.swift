import MapKit
import SwiftUI

struct MapPlacePins: MapContent {
    let places: [MapPlaceRecord]
    let selectedID: String?
    let onSelect: (String) -> Void

    var body: some MapContent {
        ForEach(places) { place in
            Annotation(place.name.japanese, coordinate: place.coordinate.point, anchor: .bottom) {
                MapPlaceButton(place: place, isSelected: place.id == selectedID, onSelect: onSelect)
            }
            .annotationTitles(.hidden)
        }
    }
}

struct MapPlaceButton: View {
    let place: MapPlaceRecord
    let isSelected: Bool
    let onSelect: (String) -> Void

    var body: some View {
        MapPin(place: MapPlace(place), size: isSelected || place.isLandmark ? .large : .small)
            .frame(width: MapPinLayout.pinBox.width, height: MapPinLayout.pinBox.height, alignment: .bottom)
            .background { DrawnOnce().allowsHitTesting(false).accessibilityHidden(true) }
            .contentShape(Rectangle())
            .onTapGesture(perform: select)
            .accessibilityElement(children: .combine)
            .accessibilityValue(Text(place.kind.category.title))
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction(.default, select)
            .accessibilityIdentifier("map.place.\(place.id)")
    }

    func select() {
        onSelect(place.id)
    }
}

struct DrawnOnce: UIViewRepresentable {
    func makeUIView(context: Context) -> DrawnOnceAnchor {
        DrawnOnceAnchor()
    }

    func updateUIView(_ anchor: DrawnOnceAnchor, context: Context) {}
}

final class DrawnOnceAnchor: UIView {
    override func didMoveToWindow() {
        super.didMoveToWindow()
        let above = sequence(first: self as UIView) { $0.superview }
        let pin = above.first { $0 is MKAnnotationView }
        pin?.layer.rasterizationScale = traitCollection.displayScale
        pin?.layer.shouldRasterize = true
    }
}

extension MapPlace {
    init(_ record: MapPlaceRecord) {
        self.init(id: record.id, name: record.name, icon: record.kind.icon, layer: record.kind.layer)
    }
}

#Preview("Map · Place pins", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        HStack(spacing: 0) {
            ForEach(MapPlaceSample.all) { place in
                MapPlaceButton(place: place, isSelected: false) { _ in }
            }
        }
    }
}
