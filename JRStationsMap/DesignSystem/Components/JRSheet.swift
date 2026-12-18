import SwiftUI

struct JRGrabber: View {
    var body: some View {
        Capsule()
            .fill(JRPalette.grabber)
            .frame(width: JRSpacing.space40, height: JRSpacing.space4)
            .accessibilityHidden(true)
    }
}

struct JRBottomSheet<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JRGrabber()
                .frame(maxWidth: .infinity)
            content
        }
        .padding(.top, JRSpacing.space10)
        .padding(.horizontal, JRSpacing.space20)
        .padding(.bottom, JRSpacing.space28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            JRPalette.surface,
            in: .rect(topLeadingRadius: JRRadius.radius24, topTrailingRadius: JRRadius.radius24)
        )
    }
}

struct JRDistanceSummary: View {
    let distance: String
    let walkTime: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: JRSpacing.space8) {
            Text(distance)
                .jrTextStyle(.headline)
                .foregroundStyle(JRPalette.ink)
            Text(walkTime)
                .jrTextStyle(.secondary)
                .foregroundStyle(JRPalette.textMuted)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    JRBottomSheet {
        JRBilingualTitle(title: "Tō-ji", japanese: "東寺", scale: .sheet)
        JRDistanceSummary(distance: "420 m", walkTime: "6 min walk")
    }
    .background(JRPalette.mapLand.color)
}
