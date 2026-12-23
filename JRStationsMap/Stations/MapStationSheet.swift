import SwiftUI

struct MapStationSheet: View {
    let selection: MapSelection
    var isNearest = false
    var trip: StationTrip?
    let onOpen: (Route) -> Void
    var onDeselect: (() -> Void)?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var detail: StationDetail { selection.detail }

    var body: some View {
        BottomSheet(handle: handle) {
            headerLayout {
                title
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let trip {
                    TripSummary(
                        distance: trip.distance, walkMinutes: trip.walkMinutes,
                        alignment: isLargeText ? .leading : .trailing
                    )
                    .fixedSize()
                    .padding(.top, Space.pt4)
                    .accessibilityIdentifier("map.sheet.trip")
                }
            }
            if !detail.lines.isEmpty {
                StationSheetLines(lines: SearchMeta.chips(detail.lines.map(\.line)))
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("map.sheet.lines")
            }
            buttonLayout {
                JRButton(title: "駅の詳細", kind: .primary, action: open)
                    .accessibilityIdentifier("map.sheet.open")
                if selection.hasPlaces {
                    JRButton(title: "周辺スポット", kind: .secondary, action: openNearby)
                        .accessibilityIdentifier("map.sheet.nearby")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("map.sheet")
    }

    func open() {
        onOpen(.station(detail.id))
    }

    func openNearby() {
        onOpen(.nearby(detail.id))
    }

    var handle: SheetHandle? {
        onDeselect.map { SheetHandle(label: "駅の選択を解除", identifier: "map.sheet.deselect", action: $0) }
    }

    private var isLargeText: Bool { dynamicTypeSize.isAccessibilitySize }

    private var headerLayout: AnyLayout {
        isLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.pt8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Space.pt12))
    }

    private var buttonLayout: AnyLayout {
        isLargeText ? AnyLayout(VStackLayout(spacing: Space.pt10)) : AnyLayout(HStackLayout(spacing: Space.pt10))
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: Space.pt4) {
            eyebrow
                .textCase(.uppercase)
                .jrTextStyle(.eyebrow)
                .foregroundStyle(Color(.textSecondary))
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Space.pt10) { names }
                VStack(alignment: .leading, spacing: 0) { names }
            }
            .foregroundStyle(Color(.ink))
            .lineLimit(isLargeText ? 2 : 1)
            .minimumScaleFactor(0.6)
        }
    }

    @ViewBuilder private var names: some View {
        Text(detail.summary.name.resolved(for: locale))
            .jrTextStyle(.titleSheet)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("map.sheet.name")
        Text(detail.summary.name.counterpart(for: locale))
            .jrTextStyle(.jpSheet)
            .accessibilityHidden(true)
    }

    @ViewBuilder private var eyebrow: some View {
        if isNearest {
            Text("最寄り駅")
                .accessibilityIdentifier("map.sheet.nearest")
        } else if let city = detail.summary.city {
            Text(city.resolved(for: locale))
        }
    }
}

struct StationSheetLines: View {
    let lines: [RailLine]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(lines)
            rows
            ScrollView(.horizontal, showsIndicators: false) {
                rows
                    .padding(.horizontal, Space.pt20)
            }
            .padding(.horizontal, -Space.pt20)
        }
    }

    static func halves(of lines: [RailLine]) -> [[RailLine]] {
        let first = (lines.count + 1) / 2
        return [Array(lines.prefix(first)), Array(lines.dropFirst(first))].filter { !$0.isEmpty }
    }

    private var rows: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            ForEach(Self.halves(of: lines), id: \.self) { row($0) }
        }
    }

    private func row(_ lines: [RailLine]) -> some View {
        HStack(spacing: Space.pt6) {
            ForEach(lines) { LineBadge(line: $0).fixedSize() }
        }
    }
}

struct StationSheetReserve: View {
    let onOpen: (Route) -> Void

    var body: some View {
        MapStationSheet(selection: StationSample.tallest, isNearest: true, trip: StationSample.trip, onOpen: onOpen)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .hidden()
            .allowsHitTesting(false)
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
        MapStationSheet(selection: StationSample.nearby, isNearest: true, trip: StationSample.trip) { _ in }
            .padding(.top, Space.pt40)
    }
}

#Preview("Map · Nearest station sheet in Japanese", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapStationSheet(selection: StationSample.nearby, isNearest: true, trip: StationSample.trip) { _ in }
            .padding(.top, Space.pt40)
            .japanese()
    }
}

#Preview("Map · Station sheet with a long name", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapStationSheet(selection: StationSample.longName, trip: StationSample.trip) { _ in }
            .padding(.top, Space.pt40)
    }
}

#Preview("Map · Station sheet with many lines", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapStationSheet(selection: StationSample.manyLines) { _ in }
            .padding(.top, Space.pt40)
    }
}

#Preview("Map · Station sheet at the height kept free", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapStationSheet(selection: StationSample.tallest, isNearest: true, trip: StationSample.trip) { _ in }
            .padding(.top, Space.pt40)
    }
}

#Preview("Map · Station sheet in large text", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapStationSheet(selection: StationSample.nearby, isNearest: true, trip: StationSample.trip) { _ in }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, Space.pt40)
            .dynamicTypeSize(.accessibility3)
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
