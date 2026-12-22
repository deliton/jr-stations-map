import SwiftUI

enum StatValue {
    case year(YearSpan)
    case count(Int)
    case distance(TravelDistance)

    var text: Text {
        switch self {
        case .year(let years): years.text
        case .count(let count): Text(count, format: IntegerFormatStyle<Int>())
        case .distance(let distance): distance.text
        }
    }
}

struct Stat: Identifiable {
    let id: String
    let label: LocalizedStringKey
    let value: StatValue

    static var opened: Stat { Stat(id: "opened", label: "開業", value: .year(YearSpan(start: 1877))) }

    static var kyotoFacts: [Stat] {
        [
            .opened,
            Stat(id: "building", label: "駅舎", value: .year(YearSpan(start: 1997))),
            Stat(id: "jr-lines", label: "JR路線", value: .count(5)),
        ]
    }
}

struct StatTile: View {
    let stat: Stat

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt2) {
            Text(stat.label)
                .jrTextStyle(.smallLabel)
                .foregroundStyle(Color(.textSecondary))
            stat.value.text
                .jrTextStyle(.statValue)
                .foregroundStyle(Color(.ink))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.pt12)
        .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct StatGrid: View {
    let stats: [Stat]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.pt8)) : AnyLayout(HStackLayout(spacing: Space.pt8))
        layout {
            ForEach(stats) { stat in
                StatTile(stat: stat)
            }
        }
    }
}

#Preview("StatTile · Grid", traits: .sizeThatFitsLayout) {
    PreviewPair { StatGrid(stats: Stat.kyotoFacts) }
}

#Preview("StatTile · Single", traits: .sizeThatFitsLayout) {
    PreviewPair { StatTile(stat: .opened) }
}
