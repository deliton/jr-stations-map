import SwiftUI

enum HistorySample {
    static let stationSource = TextSource(
        id: "S1",
        title: "京都駅",
        url: URL(string: "https://ja.wikipedia.org/wiki/%E4%BA%AC%E9%83%BD%E9%A7%85"),
        historyURL: URL(
            string: "https://ja.wikipedia.org/w/index.php?title=%E4%BA%AC%E9%83%BD%E9%A7%85&action=history"
        ),
        license: StationSample.source.license,
        licenseURL: StationSample.source.licenseURL,
        notice: StationSample.source.notice
    )

    static let events = [
        HistoryEvent(
            year: 1877,
            text: LocalizedText(
                japanese: "京都停車場として開業する。",
                english: "The station opens as Kyōto Stopping Place."
            ),
            sourceID: "S1"
        ),
        HistoryEvent(
            year: 1964,
            text: LocalizedText(
                japanese: "東海道新幹線の京都駅が開業する。",
                english: "Kyōto Station on the Tōkaidō Shinkansen opens."
            ),
            sourceID: "S1"
        ),
        HistoryEvent(
            year: 1997,
            text: LocalizedText(japanese: "京都駅ビルが全面開業する。", english: "The station building complex fully opens."),
            sourceID: "S1"
        ),
    ]

    static let town = TownHistory(
        id: "Q1077022",
        name: StationSample.town.name,
        events: [
            HistoryEvent(
                year: 1889,
                text: LocalizedText(
                    japanese: "上京区と下京区を市域とする市制施行により京都市が発足する。",
                    english: "Municipal status takes effect and Kyoto City is established, "
                        + "with the wards including Shimogyō-ku as its territory."
                ),
                sourceID: "S2"
            )
        ],
        highlights: [
            TownHighlight(
                title: LocalizedText(japanese: "都の南側", english: "The lower side of the capital"),
                text: LocalizedText(
                    japanese: "平安時代末期に京都の南側は下辺と呼ばれ、中世に下京となった。",
                    english: "In the late Heian period, the southern side of Kyōto was called Shimonowatari, "
                        + "and in the medieval period it became a city district."
                ),
                sourceID: "S2"
            ),
            TownHighlight(
                text: LocalizedText(
                    japanese: "1934年、室戸台風接近による強風で下京区役所が倒壊した。",
                    english:
                        "In 1934, strong winds from an approaching typhoon knocked down the Shimogyō-ku ward office."
                ),
                sourceID: "S2"
            ),
            StationSample.town.highlights[0],
        ],
        sources: [StationSample.source]
    )

    static let story = StationStory(
        title: LocalizedText(japanese: "御所の南に十二世紀", english: "Twelve centuries south of the palace"),
        intro: LocalizedText(
            japanese: "駅は平安京の南の端、かつて正門が建っていたあたりにある。",
            english: "The station sits near the southern edge of the old capital, where its main gate once stood."
        ),
        today: LocalizedText(
            japanese: "現在の駅ビルは原広司の設計で、1997年に開業した。",
            english: "Kyoto Station's current building, designed by Hiroshi Hara, opened in 1997."
        )
    )

    static let glossary = [
        GlossaryEntry(
            term: LocalizedText(japanese: "下京", english: "Shimogyō"),
            reading: "しもぎょう",
            explanation: LocalizedText(
                japanese: "都の南側の町。今は京都駅がある区の名前。",
                english: "The lower city. Today the ward that holds Kyoto Station."
            )
        ),
        GlossaryEntry(
            term: LocalizedText(japanese: "町家", translation: nil),
            reading: "まちや",
            explanation: LocalizedText(
                japanese: "店先のある細長い木造の町家。",
                english: "Narrow wooden townhouses with shop fronts."
            )
        ),
    ]

    static let kyoto = StationHistory(
        events: events, glossary: glossary, sources: [stationSource], town: town, story: story
    )

    static let empty = StationHistory(events: [], glossary: [], sources: [], town: nil)

    static let plain = StationHistory(events: events, glossary: [], sources: [stationSource], town: nil)

    static var page: HistoryPage {
        HistoryPage(history: kyoto, station: StationSample.kyotoSummary.name)
    }
}

#Preview("History · Kyoto", traits: .sizeThatFitsLayout) {
    PreviewPair {
        StationHistorySection(page: HistorySample.page, isAnimated: false, onNearby: {})
    }
}

#Preview("History · Story still missing", traits: .sizeThatFitsLayout) {
    PreviewPair {
        StationHistorySection(
            page: HistoryPage(history: HistorySample.plain, station: StationSample.kyotoSummary.name),
            isAnimated: false
        )
    }
}

#Preview("History · Curiosity open", traits: .sizeThatFitsLayout) {
    PreviewPair {
        if let curiosity = HistorySample.page.curiosities.first {
            CuriosityCard(curiosity: curiosity, isOpen: true)
        }
    }
}
