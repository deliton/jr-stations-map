import SwiftUI

struct ScreenCredit: Identifiable {
    let id: String
    let text: LocalizedStringKey
    var url: URL?

    static let lineShapes = ScreenCredit(
        id: "mlit-n02", text: "路線の形：「国土数値情報（鉄道データ）」（国土交通省）、CC BY 4.0、加工して作成")
    static let openStreetMap = ScreenCredit(
        id: "osm", text: "© OpenStreetMap contributors", url: URL(string: "https://www.openstreetmap.org/copyright"))
}

struct ScreenCreditsFooter: View {
    let credits: [ScreenCredit]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt4) {
            Text("出典")
                .textCase(.uppercase)
                .jrTextStyle(.smallLabel)
                .foregroundStyle(Color(.textMuted))
                .accessibilityAddTraits(.isHeader)
            ForEach(credits) { credit in
                if let url = credit.url {
                    Link(credit.text, destination: url)
                        .foregroundStyle(Color(.textSecondary))
                } else {
                    Text(credit.text)
                        .foregroundStyle(Color(.textMuted))
                }
            }
            .jrTextStyle(.meta)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Space.pt8)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.credits")
    }
}

#Preview("ScreenCreditsFooter · Line shapes and OpenStreetMap", traits: .sizeThatFitsLayout) {
    PreviewPair { ScreenCreditsFooter(credits: [.lineShapes, .openStreetMap]) }
}
