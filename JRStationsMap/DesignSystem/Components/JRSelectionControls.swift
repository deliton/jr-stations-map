import SwiftUI

struct JRSegment<Value: Hashable>: Identifiable {
    let value: Value
    let title: String
    var icon: JRIcon?

    var id: Value { value }
}

extension JRSegment: Sendable where Value: Sendable {}

enum JRSelection {
    static func select<Value>(_ value: Value, in binding: Binding<Value>) -> () -> Void {
        { binding.wrappedValue = value }
    }

    static func toggle(_ binding: Binding<Bool>) -> () -> Void {
        { binding.wrappedValue.toggle() }
    }
}

private struct JRSegmentButton<Label: View>: View {
    let isSelected: Bool
    let minHeight: CGFloat
    let action: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        Button(action: action) {
            label
                .foregroundStyle(isSelected ? JRPalette.surface : JRPalette.textStrong)
                .frame(maxWidth: .infinity, minHeight: minHeight)
                .background(isSelected ? JRPalette.ink : JRPalette.clear, in: .rect(cornerRadius: JRRadius.radius12))
                .contentShape(.rect(cornerRadius: JRRadius.radius12))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct JRSegmentedControl<Value: Hashable>: View {
    @Binding var selection: Value
    let segments: [JRSegment<Value>]

    var body: some View {
        HStack(spacing: JRSpacing.space6) {
            ForEach(segments) { segment in
                JRSegmentButton(
                    isSelected: segment.value == selection,
                    minHeight: JRSize.control,
                    action: JRSelection.select(segment.value, in: $selection)
                ) {
                    Text(segment.title)
                        .jrTextStyle(.label)
                }
            }
        }
        .padding(JRSpacing.space4)
        .background(JRPalette.track, in: .rect(cornerRadius: JRRadius.radius14))
    }
}

struct JRFilterBar<Value: Hashable>: View {
    @Binding var selection: Value
    let segments: [JRSegment<Value>]

    var body: some View {
        HStack(spacing: JRSpacing.space4) {
            ForEach(segments) { segment in
                JRSegmentButton(
                    isSelected: segment.value == selection,
                    minHeight: JRSize.filterSegment,
                    action: JRSelection.select(segment.value, in: $selection)
                ) {
                    VStack(spacing: JRSpacing.space2) {
                        JRIconView(icon: segment.icon ?? .grid, size: JRIconSize.xLarge)
                        Text(segment.title)
                            .jrTextStyle(.caption)
                            .lineLimit(1)
                    }
                }
            }
        }
        .padding(JRSpacing.space4)
        .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius16))
    }
}

enum JRToggleMarker {
    case station(JRRailLine)
    case category(JRPlaceCategory)
}

struct JRLayerToggle: View {
    let title: String
    let marker: JRToggleMarker
    @Binding var isOn: Bool

    var body: some View {
        Button(action: JRSelection.toggle($isOn)) {
            HStack(spacing: JRSpacing.space8) {
                markerView
                Text(title)
                    .jrTextStyle(.chip)
            }
            .foregroundStyle(isOn ? JRPalette.ink : JRPalette.onDarkSecondary)
            .padding(.horizontal, JRSpacing.space14)
            .frame(height: JRSize.control)
            .background(isOn ? JRPalette.surface : JRPalette.scrimSoft, in: .rect(cornerRadius: JRRadius.radius12))
            .overlay {
                RoundedRectangle(cornerRadius: JRRadius.radius12)
                    .strokeBorder(isOn ? JRPalette.surface : JRPalette.darkOutline, lineWidth: JRStroke.hairline)
            }
            .contentShape(.rect(cornerRadius: JRRadius.radius12))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    @ViewBuilder private var markerView: some View {
        switch marker {
        case .station(let line):
            Circle()
                .strokeBorder(line.tint, lineWidth: JRStroke.focus)
                .background(Circle().fill(JRPalette.surface))
                .frame(width: JRSpacing.space10, height: JRSpacing.space10)
        case .category(let category):
            JRCategoryIcon(category: category, diameter: JRIconSize.xLarge)
        }
    }
}

#Preview {
    @Previewable @State var mode = JRCatalogMode.map
    @Previewable @State var filter = JRCatalogFilter.all
    @Previewable @State var isOn = true
    VStack(spacing: 12) {
        JRSegmentedControl(selection: $mode, segments: JRCatalogMode.segments)
        JRFilterBar(selection: $filter, segments: JRCatalogFilter.segments)
        JRLayerToggle(title: "Stations", marker: .station(.kyoto), isOn: $isOn)
    }
    .padding()
    .background(JRPalette.mapLand.color)
}
