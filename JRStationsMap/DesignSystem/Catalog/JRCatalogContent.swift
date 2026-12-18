import SwiftUI

struct JRCatalogContent: View {
    var body: some View {
        JRCatalogSection(id: "content", title: "Labels and cards") {
            labels
            lines
            cards
            photos
        }
    }

    private var labels: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JREyebrow(text: "Titles")
            JRBilingualTitle(
                title: "Kyoto",
                japanese: "京都",
                eyebrow: "JR West · Station",
                eyebrowTint: JRPalette.accentRed,
                subtitle: "Five JR lines meet here."
            )
            JRBilingualTitle(title: "Fushimi Inari", japanese: "伏見稲荷", scale: .sheet)
            JRSectionHeader(title: "Nearby", trailing: "12 places")
            HStack(spacing: JRSpacing.space8) {
                JRPill(text: "Now")
                JRPill(text: "Heritage", tint: JRPalette.heritage)
                JRPhotoCounter(index: 1, total: 4)
            }
            HStack(spacing: JRSpacing.space8) {
                ForEach(JRPlaceCategory.allCases) { category in
                    JRCategoryBadge(category: category)
                }
            }
            JRPageDots(count: 4, current: 1)
                .padding(JRSpacing.space8)
                .background(JRPalette.ink, in: .capsule)
            HStack(spacing: JRSpacing.space16) {
                ForEach(JRSurfaceTone.allCases) { tone in
                    Text(tone.rawValue.capitalized)
                        .jrTextStyle(.label)
                        .foregroundStyle(tone.primary)
                        .padding(JRSpacing.space12)
                        .background(tone.background, in: .rect(cornerRadius: JRRadius.radius12))
                }
            }
        }
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JREyebrow(text: "Lines")
            HStack(spacing: JRSpacing.space8) {
                ForEach(JRRailLine.all.prefix(4)) { line in
                    JRLineSwatch(line: line)
                }
                JRLineBadge(line: .tokaidoShinkansen)
                JRLineBadge(line: .gakkentoshi)
            }
            JRListGroup {
                JRLineRow(line: .kyoto, destination: "Osaka · Kobe")
                JRLineRow(line: .sagano, destination: "Saga-Arashiyama · Kameoka")
                JRLineRow(line: .nara, destination: "Uji · Nara")
            }
            JRStatRow(stats: [
                JRStat(label: "Lines", value: "5"),
                JRStat(label: "Opened", value: "1877"),
                JRStat(label: "Daily", value: "200k"),
            ])
        }
    }

    private var cards: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JREyebrow(text: "Cards")
            JRNavigationCard(
                title: "Station history",
                subtitle: "From 1877 to today",
                icon: .clock,
                action: JRCatalog.none
            )
            JRNavigationCard(
                title: "Sights nearby",
                subtitle: "12 places within 15 min",
                icon: .eye,
                iconTint: JRPalette.sights,
                tone: .dark,
                action: JRCatalog.none
            )
            JRListGroup {
                JRInfoRow(label: "Platforms", value: "0 to 34")
                JRInfoRow(label: "Exits", value: "Karasuma, Hachijō")
            }
            JRGlossaryCard(term: "Torii", japanese: "鳥居", definition: "The gate that marks the entrance to a shrine.")
            JRTextCard(paragraphs: [
                "Kyoto Station opened in 1877 on the line between Kobe and Osaka.",
                "The current building dates from 1997.",
            ])
        }
    }

    private var photos: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JREyebrow(text: "Photos and places")
            JRPhotoSlot(caption: "Kyoto Station atrium", cornerRadius: JRRadius.radius16)
            HStack(spacing: JRSpacing.space8) {
                JRPhotoThumbnail(caption: "Atrium", icon: .atrium)
                JRPhotoThumbnail(caption: "Stairs", icon: .stairs, tint: JRRailLine.sagano.tint)
                JRPhotoThumbnail(caption: "Tower", icon: .tower, tint: JRPalette.heritage)
            }
            JRWalkTime(text: "6 min walk")
            HStack(alignment: .top, spacing: JRSpacing.space12) {
                JRPlaceCard(
                    title: "Tō-ji",
                    japanese: "東寺",
                    category: .temple,
                    walkTime: "15 min",
                    action: JRCatalog.none
                )
                JRPlaceCard(
                    title: "Ramen Street",
                    japanese: "拉麺小路",
                    category: .food,
                    walkTime: "3 min",
                    action: JRCatalog.none
                )
            }
        }
    }
}

#Preview {
    ScrollView {
        JRCatalogContent()
            .padding()
    }
    .background(JRPalette.canvas.color)
}
