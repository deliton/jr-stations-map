import SwiftUI

struct Prose: View {
    let text: String

    var body: some View {
        Text(text)
            .jrTextStyle(.bodyLong)
            .foregroundStyle(Color(.textBody))
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct TextCard: View {
    let paragraphs: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt12) {
            ForEach(paragraphs, id: \.self) { paragraph in
                Prose(text: paragraph)
            }
        }
        .padding(Space.pt18)
        .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
    }
}

enum TextSample {
    static let unesco =
        "Tō-ji was listed as a World Heritage Site in 1994, "
        + "as part of the Historic Monuments of Ancient Kyoto."
}

#Preview("TextCard · Card", traits: .sizeThatFitsLayout) {
    PreviewPair { TextCard(paragraphs: [TextSample.unesco]) }
}

#Preview("TextCard · Prose", traits: .sizeThatFitsLayout) {
    PreviewPair { Prose(text: TextSample.unesco) }
}
