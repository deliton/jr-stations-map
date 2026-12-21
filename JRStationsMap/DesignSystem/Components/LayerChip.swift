import SwiftUI

struct MapLayer: Identifiable {
    enum Marker {
        case dot
        case badge(ImageResource, PinLayer)
    }

    let id: String
    let title: LocalizedStringKey
    let marker: Marker

    static var stations: MapLayer { MapLayer(id: "stations", title: "駅", marker: .dot) }
    static var history: MapLayer { MapLayer(id: "history", title: "歴史", marker: .badge(.clockHistory, .history)) }
    static var sights: MapLayer { MapLayer(id: "sights", title: "見どころ", marker: .badge(.star, .sights)) }

    static var all: [MapLayer] { [.stations, .history, .sights] }
}

struct LayerChip: View {
    let layer: MapLayer
    @Binding var isOn: Bool

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: Space.pt8) {
                LayerChipMarker(marker: layer.marker)
                Text(layer.title)
                    .jrTextStyle(.chip)
            }
            .foregroundStyle(Color(isOn ? .onFloating : .onDarkSecondary))
            .padding(.horizontal, Space.pt14)
            .frame(minHeight: Size.hit)
            .background(Color(isOn ? .floating : .chromeOverlay), in: shape)
            .overlay(shape.strokeBorder(Color(isOn ? .floating : .chromeBorder), lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? [.isToggle, .isSelected] : .isToggle)
    }

    func toggle() {
        isOn.toggle()
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt12, style: .continuous)
    }
}

struct LayerChipMarker: View {
    let marker: MapLayer.Marker

    var body: some View {
        switch marker {
        case .dot:
            Circle()
                .fill(Color(.onColored))
                .overlay(Circle().strokeBorder(Color(.lineKyoto), lineWidth: 2))
                .frame(width: 10, height: 10)
        case .badge(let icon, let layer):
            JRIcon(resource: icon, size: Size.icon2XS)
                .foregroundStyle(Color(layer.onTint))
                .frame(width: Size.icon, height: Size.icon)
                .background(Color(layer.tint), in: Circle())
        }
    }
}

struct LayerChipToggle: View {
    let layer: MapLayer
    @State private var isOn: Bool

    init(layer: MapLayer, isOn: Bool) {
        self.layer = layer
        _isOn = State(initialValue: isOn)
    }

    var body: some View {
        LayerChip(layer: layer, isOn: $isOn)
    }
}

struct LayerChipRow: View {
    let enabled: Set<String>

    var body: some View {
        HStack(spacing: Space.pt8) {
            ForEach(MapLayer.all) { layer in
                LayerChipToggle(layer: layer, isOn: enabled.contains(layer.id))
            }
        }
    }
}

#Preview("LayerChip · On", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { LayerChipRow(enabled: ["stations", "history", "sights"]) }
}

#Preview("LayerChip · Off", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { LayerChipRow(enabled: []) }
}
