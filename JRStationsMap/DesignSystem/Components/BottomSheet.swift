import SwiftUI

struct BottomSheet<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt14) {
            Capsule()
                .fill(Color(.controlSubtle))
                .frame(width: 40, height: 4)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            content()
        }
        .padding(.top, Space.pt10)
        .padding(.horizontal, Space.pt20)
        .padding(.bottom, Space.pt28)
        .background(
            Color(.surface),
            in: UnevenRoundedRectangle(
                topLeadingRadius: Radius.pt24, topTrailingRadius: Radius.pt24, style: .continuous
            )
        )
    }
}

struct NearestStation {
    let name: String
    let kanji: String
    let distance: String
    let walk: String
    let lines: [RailLine]

    static let kyoto = NearestStation(
        name: "Kyoto", kanji: "京都", distance: "420 m", walk: "6 min walk",
        lines: [.kyoto, .sagano, .nara, .shinkansen]
    )
}

struct NearestStationSheet: View {
    let station: NearestStation
    let onOpen: () -> Void
    let onNearby: () -> Void

    var body: some View {
        BottomSheet {
            HStack(alignment: .bottom, spacing: Space.pt12) {
                VStack(alignment: .leading, spacing: Space.pt4) {
                    Text("NEAREST STATION")
                        .jrTextStyle(.eyebrow)
                        .foregroundStyle(Color(.textSecondary))
                    HStack(alignment: .firstTextBaseline, spacing: Space.pt10) {
                        Text(station.name)
                            .jrTextStyle(.titleSheet)
                            .accessibilityAddTraits(.isHeader)
                        Text(station.kanji)
                            .jrTextStyle(.jpSheet)
                    }
                    .foregroundStyle(Color(.ink))
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(station.distance)
                        .jrTextStyle(.heading)
                        .foregroundStyle(Color(.ink))
                    Text(station.walk)
                        .jrTextStyle(.caption)
                        .foregroundStyle(Color(.textSecondary))
                }
            }
            LineBadgeGroup(lines: station.lines)
            HStack(spacing: Space.pt10) {
                JRButton(title: "Open station", kind: .primary, action: onOpen)
                JRButton(title: "What's nearby", kind: .secondary, action: onNearby)
            }
        }
    }
}

#Preview("BottomSheet · Nearest station", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        NearestStationSheet(station: .kyoto, onOpen: {}, onNearby: {})
            .padding(.top, Space.pt40)
    }
}
