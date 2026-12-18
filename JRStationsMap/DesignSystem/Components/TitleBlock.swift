import SwiftUI

struct TitleBlockStyle {
    let eyebrow: JRTextStyle
    let eyebrowColor: ColorResource
    let name: JRTextStyle

    static let station = TitleBlockStyle(eyebrow: .eyebrow, eyebrowColor: .textSecondary, name: .titleStation)
    static let place = TitleBlockStyle(eyebrow: .eyebrowStrong, eyebrowColor: .historyText, name: .titlePlace)
}

struct TitleBlock: View {
    let eyebrow: String
    let name: String
    let kanji: String
    let subtitle: String
    var style: TitleBlockStyle = .station

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt4) {
            Text(eyebrow.uppercased())
                .jrTextStyle(style.eyebrow)
                .foregroundStyle(Color(style.eyebrowColor))
            FlowLayout(spacing: Space.pt12) {
                Text(name)
                    .jrTextStyle(style.name)
                    .accessibilityAddTraits(.isHeader)
                Text(kanji)
                    .jrTextStyle(.jpTitle)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Color(.ink))
            Text(subtitle)
                .jrTextStyle(.subtitle)
                .foregroundStyle(Color(.textLabel))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.pt20)
        .padding(.top, Space.pt20)
    }
}

@MainActor
enum TitleBlockSample {
    static var station: some View {
        TitleBlock(
            eyebrow: "Kyoto · Shimogyō-ku", name: "Kyoto", kanji: "京都駅",
            subtitle: "Kyōto-eki · JR West and JR Central"
        )
    }

    static var place: some View {
        TitleBlock(
            eyebrow: "Temple · UNESCO World Heritage", name: "Tō-ji", kanji: "東寺",
            subtitle: "Formally Kyō-ō-gokoku-ji · Minami-ku, Kyoto", style: .place
        )
    }
}

#Preview("TitleBlock · Station", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { TitleBlockSample.station }
}

#Preview("TitleBlock · Place", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { TitleBlockSample.place }
}
