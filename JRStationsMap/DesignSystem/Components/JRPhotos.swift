import SwiftUI

struct JRPhotoSlot: View {
    let caption: String
    var tint = JRRailLine.kyoto.tint
    var foreground = JRPalette.surface
    var aspectRatio: CGFloat = 4 / 3
    var cornerRadius: CGFloat = 0

    var body: some View {
        Rectangle()
            .fill(tint)
            .aspectRatio(aspectRatio, contentMode: .fit)
            .overlay {
                Text(caption)
                    .jrTextStyle(.caption)
                    .foregroundStyle(foreground)
                    .multilineTextAlignment(.center)
                    .padding(JRSpacing.space10)
            }
            .clipShape(.rect(cornerRadius: cornerRadius))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(caption)
    }
}

struct JRPhotoThumbnail: View {
    let caption: String
    let icon: JRIcon
    var tint = JRRailLine.kyoto.tint

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space6) {
            JRPhotoSlot(caption: "Photo", tint: tint, cornerRadius: JRRadius.radius10)
            HStack(spacing: 5) {
                JRIconView(icon: icon, size: JRIconSize.xSmall)
                Text(caption)
                    .jrTextStyle(.caption)
                    .lineLimit(1)
            }
            .foregroundStyle(JRPalette.textStrong)
        }
        .frame(width: 82)
        .accessibilityElement(children: .combine)
    }
}

struct JRWalkTime: View {
    let text: String

    var body: some View {
        HStack(spacing: 5) {
            JRIconView(icon: .walk, size: JRIconSize.small)
            Text(text)
                .jrTextStyle(.badge)
        }
        .foregroundStyle(JRPalette.textStrong)
    }
}

struct JRPlaceCard: View {
    let title: String
    let japanese: String
    let category: JRPlaceCategory
    let walkTime: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                JRPhotoSlot(
                    caption: "\(title) photo",
                    tint: category.tint,
                    foreground: category.foreground,
                    aspectRatio: 1
                )
                .overlay(alignment: .topLeading) {
                    JRCategoryBadge(category: category)
                        .padding(JRSpacing.space8)
                }
                details
            }
            .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius18))
            .clipShape(.rect(cornerRadius: JRRadius.radius18))
        }
        .buttonStyle(.plain)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space2) {
            Text(title)
                .jrTextStyle(.cardTitle)
                .foregroundStyle(JRPalette.ink)
                .lineLimit(2)
            Text(japanese)
                .jrTextStyle(.japaneseMeta)
                .foregroundStyle(JRPalette.textMuted)
            JRWalkTime(text: walkTime)
                .padding(.top, JRSpacing.space6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, JRSpacing.space12)
        .padding(.top, JRSpacing.space10)
        .padding(.bottom, JRSpacing.space12)
    }
}

#Preview {
    HStack(alignment: .top) {
        JRPlaceCard(title: "Tō-ji", japanese: "東寺", category: .temple, walkTime: "15 min", action: {})
        JRPhotoThumbnail(caption: "Atrium", icon: .atrium)
    }
    .padding()
    .background(JRPalette.canvas.color)
}
