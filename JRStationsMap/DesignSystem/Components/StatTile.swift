import SwiftUI

struct Stat: Identifiable, Hashable {
    let label: String
    let value: String

    var id: String { label }

    static let kyotoStation: [Stat] = [
        Stat(label: "Opened", value: "1877"),
        Stat(label: "Building", value: "1997"),
        Stat(label: "JR lines", value: "5"),
    ]
}

struct StatTile: View {
    let stat: Stat

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt2) {
            Text(stat.label)
                .jrTextStyle(.smallLabel)
                .foregroundStyle(Color(.textSecondary))
            Text(stat.value)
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

    var body: some View {
        HStack(spacing: Space.pt8) {
            ForEach(stats) { stat in
                StatTile(stat: stat)
            }
        }
    }
}

#Preview("StatTile · Grid", traits: .sizeThatFitsLayout) {
    PreviewPair { StatGrid(stats: Stat.kyotoStation) }
}

#Preview("StatTile · Single", traits: .sizeThatFitsLayout) {
    PreviewPair { StatTile(stat: Stat(label: "Opened", value: "1877")) }
}
