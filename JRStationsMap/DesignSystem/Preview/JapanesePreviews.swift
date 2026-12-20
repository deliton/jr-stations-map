import SwiftUI

extension View {
    func japanese() -> some View {
        environment(\.locale, Locale(identifier: "ja_JP"))
    }
}

@MainActor
enum JapanesePreview {
    static func station(_ action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: Space.pt16) {
            TitleBlockSample.station
            StatGrid(stats: Stat.kyotoFacts)
            SegmentedControl(options: Segment.stationSections, selection: .constant("overview"))
            ListGroup(title: "この駅の路線", items: ListItem.kyotoLines, note: ListGroupPreview.note)
            NavCardPreview.history(action)
            NavCardPreview.nearby(action)
            ButtonPreview.sheetActions(action)
        }
        .japanese()
    }

    static func map(_ action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: Space.pt16) {
            SearchBar(action: action)
            LayerChipRow(enabled: ["stations", "history"])
            MapCallout(place: .toji, category: .temple, walkMinutes: 15, placement: .abovePin, action: action)
            MapPinRow(size: .large)
            HStack(spacing: Space.pt10) {
                InterchangeHub(lines: [.kyoto, .biwako, .sagano, .nara])
                StationHubLabel(name: LocalizedText(japanese: "京都", english: "Kyoto"))
            }
            StationDotLabel(line: .kyoto, name: LocalizedText(japanese: "東福寺", english: "Tōfukuji"))
            JRButton(title: "地図を開く", icon: .map, kind: .chip, action: action)
        }
        .japanese()
    }

    static func place(onSelect: @escaping (Place) -> Void, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: Space.pt16) {
            TitleBlockSample.place
            FilterGroup(selection: .constant(.temple))
            PlaceGrid(places: Place.nearKyoto, onSelect: onSelect)
            KeyValueList(rows: KeyValue.toji)
            TextCard(paragraphs: [TextSample.unesco])
            JRButton(title: "Google マップで開く", icon: .pin, kind: .primaryLarge, action: action)
        }
        .japanese()
    }

    static func search(
        onBack: @escaping () -> Void, onResult: @escaping (SearchResult) -> Void, onRecent: @escaping (String) -> Void
    ) -> some View {
        VStack(spacing: 0) {
            SearchHeader(text: .constant("京"), isEditing: .constant(true), onBack: onBack)
            SearchResultsList(query: "京", onSelect: onResult)
            RecentSearches(items: ["伏見稲荷", "嵐山", "奈良線"], onSelect: onRecent)
            SearchLoadingState(query: "京", isAnimated: false)
            SearchEmptyState(query: "京x")
        }
        .japanese()
    }
}

#Preview("Japanese · Station", traits: .sizeThatFitsLayout) {
    PreviewPair { JapanesePreview.station {} }
}

#Preview("Japanese · Nearest station", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        NearestStationSheet(station: .kyoto, onOpen: {}, onNearby: {})
            .padding(.top, Space.pt40)
            .japanese()
    }
}

#Preview("Japanese · Map", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { JapanesePreview.map {} }
}

#Preview("Japanese · Place", traits: .sizeThatFitsLayout) {
    PreviewPair { JapanesePreview.place(onSelect: { _ in }, action: {}) }
}

#Preview("Japanese · Photos", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) {
        PhotoGallery(style: .station, thumbs: PhotoThumb.kyotoStation, current: .constant(1)) {}
            .japanese()
    }
}

#Preview("Japanese · Timeline", traits: .sizeThatFitsLayout) {
    PreviewPair {
        HistoryTimeline(events: TimelineEvent.kyoto, today: TimelineEvent.kyotoToday, isAnimated: false) {}
            .japanese()
    }
}

#Preview("Japanese · Glossary", traits: .sizeThatFitsLayout) {
    PreviewPair { GlossaryList(entries: GlossarySample.terms).japanese() }
}

#Preview("Japanese · Search", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { JapanesePreview.search(onBack: {}, onResult: { _ in }, onRecent: { _ in }) }
}

#Preview("Japanese · Buttons on dark", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .ink) { ButtonPreview.onDark {}.japanese() }
}
