import SwiftUI

struct TownFact: Hashable, Sendable {
    let town: LocalizedText
    let text: LocalizedText
    let source: TextSource?

    init?(town: TownHistory?) {
        guard let town, let first = town.highlights.first else { return nil }
        self.town = town.name
        text = first.text
        source = town.sources.first
    }
}

struct TownFactCard: View {
    let fact: TownFact
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            Text("ご存じですか？")
                .textCase(.uppercase)
                .jrTextStyle(.eyebrow)
                .foregroundStyle(Color(.historyText))
            Text(fact.town.resolved(for: locale))
                .jrTextStyle(.term)
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
            Text(fact.text.resolved(for: locale))
                .jrTextStyle(.body)
                .foregroundStyle(Color(.textBody))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.pt18)
        .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("station.fact")
    }
}

#Preview("Station · Did you know", traits: .sizeThatFitsLayout) {
    PreviewPair {
        if let fact = StationSample.content.fact {
            TownFactCard(fact: fact)
        }
    }
}
