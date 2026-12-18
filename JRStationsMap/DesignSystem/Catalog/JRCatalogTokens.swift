import SwiftUI

struct JRCatalogTypography: View {
    var body: some View {
        JRCatalogSection(id: "typography", title: "Typography") {
            group("Display · Space Grotesk", styles: JRTextStyle.display, sample: "Kyoto Station")
            group("Interface · Inter", styles: JRTextStyle.interface, sample: "Search JR stations")
            group("Japanese · Noto Sans JP", styles: JRTextStyle.japanese, sample: "京都駅")
        }
    }

    private func group(_ title: String, styles: [JRTextStyle], sample: String) -> some View {
        VStack(alignment: .leading, spacing: JRSpacing.space12) {
            JREyebrow(text: title)
            ForEach(styles) { style in
                VStack(alignment: .leading, spacing: JRSpacing.space2) {
                    Text(sample)
                        .jrTextStyle(style)
                        .foregroundStyle(JRPalette.ink)
                    JRCatalogCaption(title: style.name, detail: JRCatalogTypography.detail(for: style))
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    static func detail(for style: JRTextStyle) -> String {
        "\(style.face.postScriptName) · \(Int(style.size)) pt · tracking \(style.tracking.formatted())"
    }
}

struct JRCatalogMetrics: View {
    var body: some View {
        JRCatalogSection(id: "metrics", title: "Spacing, radii and sizes") {
            scales
            effects
        }
    }

    private var scales: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JREyebrow(text: "Spacing")
            ForEach(JRSpacing.scale) { metric in
                HStack(spacing: JRSpacing.space12) {
                    Rectangle()
                        .fill(JRPalette.accentBlue)
                        .frame(width: metric.value, height: JRSpacing.space12)
                    JRCatalogCaption(title: metric.name, detail: "\(metric.value.formatted()) pt")
                }
                .accessibilityElement(children: .combine)
            }
            JREyebrow(text: "Corner radius")
            JRCatalogGrid(items: JRRadius.scale, columns: 5) { metric in
                VStack(alignment: .leading, spacing: JRSpacing.space6) {
                    RoundedRectangle(cornerRadius: metric.value)
                        .fill(JRPalette.track)
                        .frame(width: JRSize.control, height: JRSize.control)
                    JRCatalogCaption(title: metric.name)
                }
            }
            JREyebrow(text: "Icon sizes")
            JRCatalogGrid(items: JRIconSize.scale) { metric in
                HStack(spacing: JRSpacing.space6) {
                    JRIconView(icon: .train, size: metric.value)
                        .foregroundStyle(JRPalette.ink)
                    JRCatalogCaption(title: metric.name, detail: metric.value.formatted())
                }
            }
        }
    }

    private var effects: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JREyebrow(text: "Strokes")
            JRCatalogGrid(items: JRStroke.scale) { metric in
                VStack(alignment: .leading, spacing: JRSpacing.space6) {
                    Capsule()
                        .fill(JRPalette.ink)
                        .frame(height: metric.value)
                    JRCatalogCaption(title: metric.name, detail: metric.value.formatted())
                }
            }
            JREyebrow(text: "Component sizes")
            JRCatalogGrid(items: JRSize.scale) { metric in
                JRCatalogCaption(title: metric.name, detail: "\(metric.value.formatted()) pt")
            }
            JREyebrow(text: "Shadows and motion")
            JRCatalogGrid(items: JRShadow.all, columns: 4) { shadow in
                VStack(alignment: .leading, spacing: JRSpacing.space8) {
                    RoundedRectangle(cornerRadius: JRRadius.radius12)
                        .fill(JRPalette.surface)
                        .frame(height: JRSpacing.space40)
                        .jrShadow(shadow)
                    JRCatalogCaption(title: shadow.name, detail: "blur \(shadow.blur.formatted())")
                }
            }
            Text(JRCatalogMetrics.motionSummary)
                .jrTextStyle(.meta)
                .foregroundStyle(JRPalette.textMuted)
        }
    }

    static let motionSummary = [
        "Pulse \(JRMotion.pulse.formatted()) s",
        "shimmer \(JRMotion.shimmer.formatted()) s",
        "spin \(JRMotion.spin.formatted()) s",
    ]
    .joined(separator: " · ")
}

struct JRCatalogIcons: View {
    var body: some View {
        JRCatalogSection(id: "icons", title: "Icons") {
            JRCatalogGrid(items: JRIcon.allCases, columns: 4) { icon in
                VStack(alignment: .leading, spacing: JRSpacing.space6) {
                    JRIconView(icon: icon, size: JRIconSize.xxLarge)
                        .foregroundStyle(JRPalette.ink)
                    JRCatalogCaption(title: icon.name)
                }
            }
        }
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 32) {
            JRCatalogTypography()
            JRCatalogMetrics()
            JRCatalogIcons()
        }
        .padding()
    }
    .background(JRPalette.canvas.color)
}
