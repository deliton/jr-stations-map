import SwiftUI

struct JRCatalogMap: View {
    var body: some View {
        JRCatalogSection(id: "map", title: "Map and sheet") {
            ZStack {
                JRMapBackdrop()
                VStack(spacing: JRSpacing.space16) {
                    HStack(spacing: JRSpacing.space16) {
                        ForEach(JRPlaceCategory.allCases) { category in
                            JRPlacePin(category: category)
                        }
                        JRPlacePin(category: .view, size: .small)
                    }
                    HStack(spacing: JRSpacing.space16) {
                        JRInterchangeMarker(lines: [.kyoto, .biwako, .sagano, .nara])
                        JRUserLocationMarker()
                        JRNumberBadge(number: 3)
                        VStack(spacing: JRSpacing.space4) {
                            JRStationDot(line: .sagano)
                            JRMapLabel(text: "Tambaguchi")
                        }
                    }
                    JRStationLabel(name: "Kyoto", japanese: "京都")
                    JRCalloutCard(title: "Tō-ji", japanese: "東寺", meta: "Temple · 15 min walk", category: .temple)
                }
                .padding(JRSpacing.space16)
            }
            .clipShape(.rect(cornerRadius: JRRadius.radius18))
            JRBottomSheet {
                JRBilingualTitle(title: "Tō-ji", japanese: "東寺", eyebrow: "Temple", scale: .sheet)
                JRDistanceSummary(distance: "420 m", walkTime: "6 min walk")
                JRButton(title: "Directions", icon: .walk, variant: .accent, action: JRCatalog.none)
                JRButton(title: "Save", variant: .secondary, action: JRCatalog.none)
            }
            .background(JRPalette.mapLand, in: .rect(cornerRadius: JRRadius.radius24))
        }
    }
}

#Preview {
    ScrollView {
        JRCatalogMap()
            .padding()
    }
    .background(JRPalette.canvas.color)
}
