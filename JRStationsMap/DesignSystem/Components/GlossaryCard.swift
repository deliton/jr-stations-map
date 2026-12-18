import SwiftUI

struct GlossaryTerm: Identifiable, Hashable {
    let term: String
    let kanji: String
    let definition: String

    var id: String { term }
}

struct GlossaryCard: View {
    let entry: GlossaryTerm

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            HStack(alignment: .firstTextBaseline, spacing: Space.pt10) {
                Text(entry.term)
                    .jrTextStyle(.term)
                    .foregroundStyle(Color(.ink))
                Text(entry.kanji)
                    .jrTextStyle(.jpTerm)
                    .foregroundStyle(Color(.historyText))
                    .accessibilityHidden(true)
            }
            Text(entry.definition)
                .jrTextStyle(.bodyCompact)
                .foregroundStyle(Color(.textBody))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.pt16)
        .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct GlossaryList: View {
    let entries: [GlossaryTerm]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Glossary")
                    .jrTextStyle(.heading)
                    .foregroundStyle(Color(.ink))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Text("\(entries.count) terms")
                    .jrTextStyle(.caption)
                    .foregroundStyle(Color(.textSecondary))
            }
            .padding(.horizontal, Space.pt4)
            ForEach(entries) { entry in
                GlossaryCard(entry: entry)
            }
        }
    }
}

#Preview("GlossaryCard · Single", traits: .sizeThatFitsLayout) {
    PreviewPair { GlossaryCard(entry: GlossarySample.terms[0]) }
}

#Preview("GlossaryCard · List", traits: .sizeThatFitsLayout) {
    PreviewPair { GlossaryList(entries: GlossarySample.terms) }
}
