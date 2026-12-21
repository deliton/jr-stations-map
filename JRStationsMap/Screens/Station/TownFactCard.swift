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
            if let source = fact.source {
                SourceCredit(source: source)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.pt18)
        .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("station.fact")
    }
}

struct SourceCredit: View {
    let source: TextSource
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt2) {
            Text(source.notice.resolved(for: locale))
                .fixedSize(horizontal: false, vertical: true)
            FlowLayout(spacing: Space.pt6) {
                if let url = source.url {
                    Link(source.title, destination: url).underline()
                        .accessibilityIdentifier("credit.article")
                }
                if let url = source.historyURL {
                    Link("執筆者", destination: url).underline()
                        .accessibilityIdentifier("credit.authors")
                }
                if let url = source.licenseURL {
                    Link(source.license, destination: url).underline()
                        .accessibilityIdentifier("credit.license")
                }
            }
        }
        .jrTextStyle(.smallLabel)
        .foregroundStyle(Color(.textSecondary))
        .tint(Color(.textSecondary))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("credit")
    }
}

#Preview("Station · Did you know", traits: .sizeThatFitsLayout) {
    PreviewPair {
        if let fact = StationSample.content.fact {
            TownFactCard(fact: fact)
        }
    }
}
