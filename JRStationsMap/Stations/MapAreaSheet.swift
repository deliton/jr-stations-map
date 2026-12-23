import SwiftUI

struct MapAreaSheet: View {
    let fact: TownFact
    var creditsOpen = false
    let onClose: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        BottomSheet {
            HStack(alignment: .firstTextBaseline, spacing: Space.pt10) {
                nameLayout {
                    Text(fact.town.resolved(for: locale))
                        .jrTextStyle(.titleSheet)
                        .accessibilityAddTraits(.isHeader)
                    Text(fact.town.counterpart(for: locale))
                        .jrTextStyle(.jpSheet)
                        .accessibilityHidden(true)
                }
                Spacer(minLength: 0)
                JRIconButton(icon: .close, label: "閉じる", kind: .plain, action: onClose)
                    .accessibilityIdentifier("map.area.close")
            }
            .foregroundStyle(Color(.ink))
            .lineLimit(isLargeText ? 2 : 1)
            .minimumScaleFactor(0.6)
        } content: {
            Text(fact.text.resolved(for: locale))
                .jrTextStyle(.body)
                .foregroundStyle(Color(.textBody))
                .fixedSize(horizontal: false, vertical: true)
            CreditsFooter(credits: ScreenCredits(sources: [fact.source].compactMap { $0 }), isOpen: creditsOpen)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("map.area")
    }

    private var isLargeText: Bool { dynamicTypeSize.isAccessibilitySize }

    private var nameLayout: AnyLayout {
        isLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.pt10))
    }
}

#Preview("Map · Area sheet", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        if let fact = StationSample.selection.fact {
            MapAreaSheet(fact: fact, onClose: {})
                .padding(.top, Space.pt40)
        }
    }
}

#Preview("Map · Area sheet, credits open", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        if let fact = StationSample.selection.fact {
            MapAreaSheet(fact: fact, creditsOpen: true, onClose: {})
                .padding(.top, Space.pt40)
        }
    }
}
