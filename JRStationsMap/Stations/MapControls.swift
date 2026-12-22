import SwiftUI

struct MapControls: View {
    @Binding var showsStations: Bool
    @Bindable var places: MapPlacesModel
    let town: LocalizedText?
    let showsArea: Bool
    let onArea: () -> Void

    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Space.pt8) {
                    LayerChip(layer: .stations, isOn: $showsStations)
                        .accessibilityIdentifier("map.layer.stations")
                    LayerChip(layer: .history, isOn: $places.showsHistory)
                        .accessibilityIdentifier("map.layer.history")
                    LayerChip(layer: .sights, isOn: $places.showsSights)
                        .accessibilityIdentifier("map.layer.sights")
                }
                .padding(.horizontal, Space.pt16)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            ZStack {
                if let town {
                    AreaChip(town: town, isOn: showsArea, action: onArea)
                        .padding(.horizontal, Space.pt16)
                }
            }
            .frame(minHeight: Size.hit)
        }
        .padding(.top, Space.pt8)
    }
}

#Preview("Map · Controls", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapControls(
            showsStations: .constant(true), places: MapPlacesModel(store: nil), town: StationSample.town.name,
            showsArea: false, onArea: {}
        )
        .frame(width: 393)
    }
}
