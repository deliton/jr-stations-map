import SwiftUI

struct SheetHandle {
    let label: LocalizedStringKey
    let identifier: String
    let action: () -> Void
}

struct SheetGrabber: View {
    let handle: SheetHandle?

    var body: some View {
        if let handle {
            bar
                .contentShape(.accessibility, Rectangle().inset(by: -Space.pt10))
                .accessibilityElement()
                .accessibilityLabel(Text(handle.label))
                .accessibilityAddTraits(.isButton)
                .accessibilityAction(.default, handle.action)
                .accessibilityIdentifier(handle.identifier)
        } else {
            bar.accessibilityHidden(true)
        }
    }

    private var bar: some View {
        Capsule()
            .fill(Color(.controlSubtle))
            .frame(width: 40, height: 4)
            .frame(maxWidth: .infinity)
    }
}

struct BottomSheet<Header: View, Content: View>: View {
    var handle: SheetHandle?
    @ViewBuilder let header: () -> Header
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt14) {
            VStack(alignment: .leading, spacing: Space.pt14) {
                SheetGrabber(handle: handle)
                header()
            }
            .padding(.horizontal, Space.pt20)
            SheetScroll {
                VStack(alignment: .leading, spacing: Space.pt14, content: content)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Space.pt20)
                    .padding(.bottom, Space.pt28)
            }
        }
        .padding(.top, Space.pt10)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: Radius.pt24, topTrailingRadius: Radius.pt24, style: .continuous)
                .fill(Color(.surface))
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

extension BottomSheet where Header == EmptyView {
    init(handle: SheetHandle? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.init(handle: handle, header: { EmptyView() }, content: content)
    }
}

struct TripSummary: View {
    let distance: TravelDistance
    let walkMinutes: Int?
    var alignment = HorizontalAlignment.trailing

    var body: some View {
        VStack(alignment: alignment, spacing: 0) {
            distance.text
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
            if let walkMinutes {
                Text("徒歩\(walkMinutes)分")
                    .jrTextStyle(.caption)
                    .foregroundStyle(Color(.textSecondary))
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct NearestStation {
    let name: LocalizedText
    let distance: TravelDistance
    let walkMinutes: Int
    let lines: [RailLine]

    static let kyoto = NearestStation(
        name: LocalizedText(japanese: "京都", english: "Kyoto"), distance: .meters(420), walkMinutes: 6,
        lines: [.kyoto, .sagano, .nara, .shinkansen]
    )
}

struct NearestStationSheet: View {
    let station: NearestStation
    let onOpen: () -> Void
    let onNearby: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        BottomSheet {
            HStack(alignment: .bottom, spacing: Space.pt12) {
                title
                Spacer(minLength: 0)
                TripSummary(distance: station.distance, walkMinutes: station.walkMinutes)
            }
            LineBadgeGroup(lines: station.lines)
            HStack(spacing: Space.pt10) {
                JRButton(title: "駅の詳細", kind: .primary, action: onOpen)
                JRButton(title: "周辺スポット", kind: .secondary, action: onNearby)
            }
        }
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: Space.pt4) {
            Text("最寄り駅")
                .textCase(.uppercase)
                .jrTextStyle(.eyebrow)
                .foregroundStyle(Color(.textSecondary))
            HStack(alignment: .firstTextBaseline, spacing: Space.pt10) {
                Text(station.name.resolved(for: locale))
                    .jrTextStyle(.titleSheet)
                    .accessibilityAddTraits(.isHeader)
                Text(station.name.counterpart(for: locale))
                    .jrTextStyle(.jpSheet)
            }
            .foregroundStyle(Color(.ink))
        }
    }
}

#Preview("BottomSheet · Nearest station", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        NearestStationSheet(station: .kyoto, onOpen: {}, onNearby: {})
            .padding(.top, Space.pt40)
    }
}
