import SwiftUI

struct GlossaryTerm: Identifiable, Hashable {
    let term: LocalizedText
    let definition: LocalizedText

    var id: String { term.japanese }
}

struct GlossaryCard: View {
    let entry: GlossaryTerm
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            HStack(alignment: .firstTextBaseline, spacing: Space.pt10) {
                Text(entry.term.resolved(for: locale))
                    .jrTextStyle(.term)
                    .foregroundStyle(Color(.ink))
                if entry.term.english != entry.term.japanese {
                    Text(entry.term.counterpart(for: locale))
                        .jrTextStyle(.jpTerm)
                        .foregroundStyle(Color(.historyText))
                        .accessibilityHidden(true)
                }
            }
            Text(entry.definition.resolved(for: locale))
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
                Text("用語集")
                    .jrTextStyle(.heading)
                    .foregroundStyle(Color(.ink))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Text("\(entries.count)語")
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
