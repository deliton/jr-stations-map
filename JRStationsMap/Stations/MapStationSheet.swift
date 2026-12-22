import SwiftUI

struct MapStationSheet: View {
    let selection: MapSelection
    var nearest: NearestStationLabel?
    let onOpen: (String) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var detail: StationDetail { selection.detail }

    private var nameLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.pt4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.pt10))
    }

    var body: some View {
        BottomSheet {
            VStack(alignment: .leading, spacing: Space.pt4) {
                eyebrow
                    .jrTextStyle(.eyebrow)
                    .foregroundStyle(Color(.textSecondary))
                nameLayout {
                    Text(detail.summary.name.resolved(for: locale))
                        .jrTextStyle(.titleSheet)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("map.sheet.name")
                    Text(detail.summary.name.counterpart(for: locale))
                        .jrTextStyle(.jpSheet)
                        .accessibilityHidden(true)
                }
                .foregroundStyle(Color(.ink))
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                .minimumScaleFactor(0.6)
            }
            if !lines.isEmpty {
                LineBadgeGroup(lines: lines)
            }
            JRButton(title: "駅の詳細", kind: .primary, action: open)
                .accessibilityIdentifier("map.sheet.open")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("map.sheet")
    }

    func open() {
        onOpen(detail.id)
    }

    @ViewBuilder private var eyebrow: some View {
        if let nearest, nearest.stationID == detail.id {
            HStack(spacing: Space.pt6) {
                Text("最寄り駅")
                    .textCase(.uppercase)
                if let distance = nearest.distance {
                    distance.text
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("map.sheet.nearest")
        } else if let city = detail.summary.city {
            Text(city.resolved(for: locale))
                .textCase(.uppercase)
        }
    }

    private var lines: [RailLine] {
        detail.lines.map { RailLine($0.line) }
    }
}

struct MapAreaSheet: View {
    let fact: TownFact
    var creditsOpen = false
    let onClose: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        BottomSheet {
            HStack(alignment: .firstTextBaseline, spacing: Space.pt10) {
                Text(fact.town.resolved(for: locale))
                    .jrTextStyle(.titleSheet)
                    .accessibilityAddTraits(.isHeader)
                Text(fact.town.counterpart(for: locale))
                    .jrTextStyle(.jpSheet)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                JRIconButton(icon: .close, label: "閉じる", kind: .plain, action: onClose)
                    .accessibilityIdentifier("map.area.close")
            }
            .foregroundStyle(Color(.ink))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            Text(fact.text.resolved(for: locale))
                .jrTextStyle(.body)
                .foregroundStyle(Color(.textBody))
                .fixedSize(horizontal: false, vertical: true)
            CreditsFooter(credits: ScreenCredits(sources: [fact.source].compactMap { $0 }), isOpen: creditsOpen)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("map.area")
    }
}

struct AreaChip: View {
    let town: LocalizedText
    let isOn: Bool
    let action: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: action) {
            Text(town.resolved(for: locale))
                .textCase(.uppercase)
                .jrTextStyle(.badge)
                .foregroundStyle(Color(isOn ? .onFloating : .onDarkSecondary))
                .padding(.vertical, Space.pt5)
                .padding(.horizontal, Space.pt10)
                .background(Color(isOn ? .floating : .inkSurface), in: shape)
                .overlay(shape.strokeBorder(Color(isOn ? .floating : .chromeBorder), lineWidth: 1))
                .frame(minHeight: Size.hit)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("\(town.resolved(for: locale))の豆知識"))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("map.area.chip")
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt8, style: .continuous)
    }
}

#Preview("Map · Station sheet", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapStationSheet(selection: StationSample.selection) { _ in }
            .padding(.top, Space.pt40)
    }
}

#Preview("Map · Nearest station sheet", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapStationSheet(
            selection: StationSample.selection,
            nearest: NearestStationLabel(stationID: StationSample.kyoto.id, distance: .meters(420))
        ) { _ in }
        .padding(.top, Space.pt40)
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

#Preview("Map · Area chip", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        HStack {
            AreaChip(town: StationSample.town.name, isOn: false) {}
            AreaChip(town: StationSample.town.name, isOn: true) {}
        }
    }
}
