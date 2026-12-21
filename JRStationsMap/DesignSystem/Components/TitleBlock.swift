import SwiftUI

struct TitleBlockStyle {
    let eyebrow: JRTextStyle
    let eyebrowColor: ColorResource
    let name: JRTextStyle

    static let station = TitleBlockStyle(eyebrow: .eyebrow, eyebrowColor: .textSecondary, name: .titleStation)
    static let place = TitleBlockStyle(eyebrow: .eyebrowStrong, eyebrowColor: .historyText, name: .titlePlace)
}

struct TitleBlock: View {
    let eyebrow: LocalizedText
    let name: LocalizedText
    let subtitle: LocalizedText?
    var style: TitleBlockStyle = .station
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt4) {
            Text(eyebrow.resolved(for: locale))
                .textCase(.uppercase)
                .jrTextStyle(style.eyebrow)
                .foregroundStyle(Color(style.eyebrowColor))
            FlowLayout(spacing: Space.pt12) {
                Text(name.resolved(for: locale))
                    .jrTextStyle(style.name)
                    .accessibilityAddTraits(.isHeader)
                Text(name.counterpart(for: locale))
                    .jrTextStyle(.jpTitle)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Color(.ink))
            if let subtitle {
                Text(subtitle.resolved(for: locale))
                    .jrTextStyle(.subtitle)
                    .foregroundStyle(Color(.textLabel))
            }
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
            eyebrow: LocalizedText(japanese: "京都市 · 下京区", english: "Kyoto · Shimogyō-ku"),
            name: LocalizedText(japanese: "京都駅", english: "Kyoto"),
            subtitle: LocalizedText(japanese: "きょうとえき · JR西日本・JR東海", english: "Kyōto-eki · JR West and JR Central")
        )
    }

    static var place: some View {
        TitleBlock(
            eyebrow: LocalizedText(japanese: "寺院 · ユネスコ世界遺産", english: "Temple · UNESCO World Heritage"),
            name: LocalizedText(japanese: "東寺", english: "Tō-ji"),
            subtitle: LocalizedText(
                japanese: "正式名称は教王護国寺 · 京都市南区", english: "Formally Kyō-ō-gokoku-ji · Minami-ku, Kyoto"
            ),
            style: .place
        )
    }
}

#Preview("TitleBlock · Station", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { TitleBlockSample.station }
}

#Preview("TitleBlock · Place", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { TitleBlockSample.place }
}
