import SwiftUI

struct CreditsScreen: View {
    var isAnimated = true
    @Environment(\.stationStore) private var store

    var body: some View {
        LoadingView(
            load: { [store] in try await store?.dataset() },
            isAnimated: isAnimated,
            content: { CreditsShell(dataset: $0) },
            placeholder: { SkeletonListCard(rows: 4).padding(Space.pt16).padding(.top, Space.pt40) }
        )
        .background(Color(.bgPage))
        .screenChrome(.square)
    }
}

struct CreditsShell: View {
    let dataset: DatasetInfo
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt12) {
                Text("このアプリについて")
                    .jrTextStyle(.titlePage)
                    .foregroundStyle(Color(.ink))
                    .accessibilityAddTraits(.isHeader)
                AppPageList(onOpen: openURL.callAsFunction)
                Text("データの出典")
                    .jrTextStyle(.heading)
                    .foregroundStyle(Color(.ink))
                    .padding(.top, Space.pt20)
                    .accessibilityAddTraits(.isHeader)
                Text("駅・路線・名所・写真のデータは、次の提供元によるものです。")
                    .jrTextStyle(.body)
                    .foregroundStyle(Color(.textSecondary))
                KeyValueList(rows: Self.rows(for: dataset))
                Text("本アプリは個人が開発した非公式アプリです。JR各社とは関係ありません。")
                    .jrTextStyle(.caption)
                    .foregroundStyle(Color(.textSecondary))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.pt8)
                    .accessibilityIdentifier("about.unofficial")
            }
            .padding(.horizontal, Space.pt16)
            .padding(.top, 64)
            .padding(.bottom, Space.pt40)
        }
        .accessibilityIdentifier("credits")
    }

    static func rows(for dataset: DatasetInfo) -> [KeyValue] {
        let credits = dataset.credits.map { credit in
            KeyValue(
                key: LocalizedText(japanese: credit.subject, english: credit.subject),
                value: LocalizedText(japanese: credit.source, english: credit.source)
            )
        }
        let fetched = dataset.fetchedOn.map { date in
            KeyValue(key: LocalizedText(japanese: "データ取得日", english: "Data fetched"), value: Self.day(date))
        }
        return credits + [fetched].compactMap { $0 }
    }

    nonisolated static func day(_ text: String) -> LocalizedText {
        guard let date = try? Date(text, strategy: .iso8601.year().month().day()) else {
            return LocalizedText(japanese: text, english: text)
        }
        let style = Date.FormatStyle(date: .long, time: .omitted, timeZone: .gmt)
        return LocalizedText(
            japanese: date.formatted(style.locale(Locale(identifier: "ja_JP"))),
            english: date.formatted(style.locale(Locale(identifier: "en_GB")))
        )
    }
}

struct CreditsButton: View {
    let kind: JRButtonKind
    let onOpen: (Route) -> Void

    var body: some View {
        JRButton(title: "情報", kind: kind, action: select)
    }

    func select() {
        onOpen(.credits)
    }
}

#Preview("Credits") {
    CreditsShell(dataset: PreviewData.dataset)
        .background(Color(.bgPage))
}

#Preview("Credits · Japanese") {
    CreditsShell(dataset: PreviewData.dataset)
        .background(Color(.bgPage))
        .japanese()
}
