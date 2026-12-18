import SwiftUI

struct JRColorGroup: Identifiable {
    let title: String
    let tokens: [JRColorToken]

    var id: String { title }

    static let all = [
        JRColorGroup(title: "Light surfaces", tokens: JRPalette.lightSurfaces),
        JRColorGroup(title: "Dark and map surfaces", tokens: JRPalette.darkSurfaces),
        JRColorGroup(title: "Text", tokens: JRPalette.content),
        JRColorGroup(title: "Accents", tokens: JRPalette.accents),
        JRColorGroup(title: "Overlays", tokens: JRPalette.overlays),
    ]
}

struct JRColorSwatch: View {
    let token: JRColorToken

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space6) {
            RoundedRectangle(cornerRadius: JRRadius.radius10)
                .fill(token)
                .frame(height: JRSpacing.space40)
                .overlay {
                    RoundedRectangle(cornerRadius: JRRadius.radius10)
                        .strokeBorder(JRPalette.divider, lineWidth: JRStroke.hairline)
                }
            JRCatalogCaption(title: token.name, detail: token.hexString)
        }
    }
}

struct JRCatalogColors: View {
    var body: some View {
        JRCatalogSection(id: "colors", title: "Colours") {
            ForEach(JRColorGroup.all) { group in
                JREyebrow(text: group.title)
                JRCatalogGrid(items: group.tokens) { token in
                    JRColorSwatch(token: token)
                }
            }
            JREyebrow(text: "Rail lines")
            ForEach(JRRailLine.all) { line in
                lineRow(line)
            }
            JREyebrow(text: "Place categories")
            JRCatalogGrid(items: JRPlaceCategory.allCases, columns: 2) { category in
                HStack(spacing: JRSpacing.space8) {
                    JRCategoryIcon(category: category, diameter: JRSize.pinSmall)
                    JRCatalogCaption(title: category.title, detail: category.pluralTitle)
                }
            }
            JREyebrow(text: "Timeline eras")
            JRCatalogGrid(items: JRGradients.timelineSteps, columns: 4) { step in
                VStack(alignment: .leading, spacing: JRSpacing.space6) {
                    JRTimelineDot(step: step)
                    JRCatalogCaption(title: step.dot.name, detail: step.year.hexString)
                }
            }
            JREyebrow(text: "Gradients")
            HStack(spacing: JRSpacing.space12) {
                gradientSample("timeline", JRGradients.timeline)
                gradientSample("now", JRGradients.now)
            }
        }
    }

    private func lineRow(_ line: JRRailLine) -> some View {
        HStack(spacing: JRSpacing.space12) {
            RoundedRectangle(cornerRadius: JRRadius.radius8)
                .fill(line.gradient)
                .frame(width: 56, height: JRSpacing.space28)
            JRLineBadge(line: line)
            Text(line.japaneseName)
                .jrTextStyle(.japaneseLabel)
                .foregroundStyle(JRPalette.textMuted)
            Spacer(minLength: 0)
            Text(line.isHighSpeed ? "High-speed" : line.tint.hexString)
                .jrTextStyle(.meta)
                .foregroundStyle(JRPalette.textMuted)
        }
    }

    private func gradientSample(_ name: String, _ gradient: LinearGradient) -> some View {
        VStack(alignment: .leading, spacing: JRSpacing.space6) {
            RoundedRectangle(cornerRadius: JRRadius.radius10)
                .fill(gradient)
                .frame(height: 64)
            JRCatalogCaption(title: name)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    ScrollView {
        JRCatalogColors()
            .padding()
    }
    .background(JRPalette.canvas.color)
}
