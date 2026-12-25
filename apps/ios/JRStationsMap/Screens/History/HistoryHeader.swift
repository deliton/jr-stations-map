import SwiftUI

struct HistoryHeader: Hashable {
    let kicker: LocalizedText
    let title: LocalizedText
    let intro: LocalizedText

    init(story: StationStory?, detail: StationDetail) {
        let station = detail.summary.name
        let place = StationFacts.eyebrow(for: detail)
        let around = Self.around(station)
        let hasEnglishTitle = story?.title?.isTranslated == true
        kicker = LocalizedText(
            japanese: story?.title == nil ? place.japanese : around.japanese,
            english: hasEnglishTitle ? around.english : place.english
        )
        title = LocalizedText(
            japanese: story?.title?.japanese ?? station.japanese,
            english: story?.title?.translation ?? station.english
        )
        intro = LocalizedText(
            japanese: story?.intro?.japanese ?? detail.about?.japanese ?? "",
            english: story?.intro?.translation ?? detail.about?.translation ?? ""
        )
    }

    static func around(_ station: LocalizedText) -> LocalizedText {
        LocalizedText(japanese: station.japanese + "周辺", english: "Around " + station.english)
    }
}

extension LocalizedText {
    var isTranslated: Bool { japanese != english }

    var translation: String? { isTranslated ? english : nil }

    func isWritten(in locale: Locale) -> Bool {
        Self.isJapanese(locale) || isTranslated
    }
}

struct StationHistoryHeader: View {
    let header: HistoryHeader
    let topInset: CGFloat
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            Text(header.kicker.resolved(for: locale))
                .textCase(.uppercase)
                .jrTextStyle(.eyebrow)
                .foregroundStyle(Color(.historyOnDark))
            Text(header.title.resolved(for: locale))
                .jrTextStyle(.titleStory)
                .foregroundStyle(Color(.onDark))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("history.title")
            if !intro.isEmpty {
                Text(intro)
                    .jrTextStyle(.bodyIntro)
                    .foregroundStyle(Color(.onDarkSecondary))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("history.intro")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.pt20)
        .padding(.top, topInset + Size.hit + Space.pt16)
        .padding(.bottom, Space.pt24)
        .background(Color(.inkSurface))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("history.header")
    }

    private var intro: String { header.intro.resolved(for: locale) }
}

#Preview("History · Header", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) {
        VStack(spacing: Space.pt16) {
            StationHistoryHeader(
                header: HistoryHeader(story: HistorySample.story, detail: StationSample.kyoto), topInset: 0
            )
            StationHistoryHeader(header: HistoryHeader(story: nil, detail: StationSample.kyoto), topInset: 0)
        }
    }
}

#Preview("History · Header in Japanese", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) {
        StationHistoryHeader(
            header: HistoryHeader(story: HistorySample.story, detail: StationSample.kyoto), topInset: 0
        )
    }
    .japanese()
}
