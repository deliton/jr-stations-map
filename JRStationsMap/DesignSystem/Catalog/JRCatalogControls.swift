import SwiftUI

enum JRCatalogMode {
    case map
    case list

    static let segments = [
        JRSegment(value: JRCatalogMode.map, title: "Map"),
        JRSegment(value: JRCatalogMode.list, title: "List"),
    ]
}

enum JRCatalogFilter {
    case all
    case temple
    case view
    case museum
    case food

    static let segments = [
        JRSegment(value: JRCatalogFilter.all, title: "All", icon: JRIcon.grid),
        JRSegment(value: JRCatalogFilter.temple, title: "Temples", icon: JRIcon.torii),
        JRSegment(value: JRCatalogFilter.view, title: "Views", icon: JRIcon.eye),
        JRSegment(value: JRCatalogFilter.museum, title: "Museums", icon: JRIcon.museum),
        JRSegment(value: JRCatalogFilter.food, title: "Food", icon: JRIcon.food),
    ]
}

struct JRCatalogControls: View {
    @State private var mode = JRCatalogMode.map
    @State private var filter = JRCatalogFilter.all
    @State private var showsStations = true
    @State private var showsTemples = false

    var body: some View {
        JRCatalogSection(id: "controls", title: "Buttons and controls") {
            buttons
            selection
        }
    }

    private var buttons: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JREyebrow(text: "Buttons")
            VStack(spacing: JRSpacing.space8) {
                ForEach(JRButtonVariant.allCases) { variant in
                    JRButton(title: variant.rawValue.capitalized, variant: variant, action: JRCatalog.none)
                }
            }
            .padding(JRSpacing.space12)
            .background(JRPalette.ink, in: .rect(cornerRadius: JRRadius.radius18))
            ForEach(JRButtonSize.allCases) { size in
                JRButton(
                    title: "Use my location",
                    icon: .navigation,
                    size: size,
                    isFullWidth: size != .compact,
                    action: JRCatalog.none
                )
            }
            JREyebrow(text: "Icon buttons")
            HStack(spacing: JRSpacing.space12) {
                ForEach(JRIconButtonTone.allCases) { tone in
                    JRIconButton(icon: .chevronLeft, label: "Back", tone: tone, action: JRCatalog.none)
                }
                JRIconButton(
                    icon: .navigation, label: "Locate me", diameter: JRSize.locateButton, action: JRCatalog.none)
            }
            .padding(JRSpacing.space12)
            .background(JRPalette.track, in: .rect(cornerRadius: JRRadius.radius18))
            JREyebrow(text: "Search bar")
            JRSearchBarButton(action: JRCatalog.none)
        }
    }

    private var selection: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JREyebrow(text: "Segmented control and filter bar")
            JRSegmentedControl(selection: $mode, segments: JRCatalogMode.segments)
            JRFilterBar(selection: $filter, segments: JRCatalogFilter.segments)
            JREyebrow(text: "Map layer toggles")
            HStack(spacing: JRSpacing.space8) {
                JRLayerToggle(title: "Stations", marker: .station(.kyoto), isOn: $showsStations)
                JRLayerToggle(title: "Temples", marker: .category(.temple), isOn: $showsTemples)
            }
            .padding(JRSpacing.space12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(JRPalette.mapLand, in: .rect(cornerRadius: JRRadius.radius18))
        }
    }
}

#Preview {
    ScrollView {
        JRCatalogControls()
            .padding()
    }
    .background(JRPalette.canvas.color)
}
