import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct MapAndSearchComponentTests {
    @Test func filterButtonSelectsItsFilter() {
        let selection = Box(PlaceFilter.all)
        FilterGroupButton(filter: .museum, selection: selection.binding).select()
        #expect(selection.value == .museum)
    }

    @Test func thumbnailSelectsItsPhoto() {
        let selection = Box(0)
        PhotoThumbnail(thumb: PhotoThumb.kyotoStation[2], index: 2, selection: selection.binding).select()
        #expect(selection.value == 2)
    }

    @Test func placeCardReportsItsPlace() {
        let chosen = Box<Place?>(nil)
        let place = Place.nearKyoto[1]
        PlaceCard(place: place) { chosen.value = $0 }.select()
        #expect(chosen.value == place)
    }

    @Test func searchRowsReportWhatWasPicked() {
        let picked = Box("")
        SearchResultRow(result: SearchResult.kyoLines[0], query: "Kyo") { picked.value = $0.name }.select()
        #expect(picked.value == "Kyoto Line")
        RecentSearchRow(text: "Arashiyama") { picked.value = $0 }.select()
        #expect(picked.value == "Arashiyama")
    }

    @Test func pressedSearchRowsGetAFill() {
        #expect(SearchRowStyle.fill(isPressed: false) == .clear)
        #expect(SearchRowStyle.fill(isPressed: true) != SearchRowStyle.fill(isPressed: false))
    }

    @Test func highlightSplitsAroundTheMatch() {
        let middle = SearchHighlight("Tokyo", query: "kyo")
        #expect([middle.prefix, middle.match, middle.suffix] == ["To", "kyo", ""])
        let accented = SearchHighlight("Tō-ji", query: "to")
        #expect([accented.prefix, accented.match, accented.suffix] == ["", "Tō", "-ji"])
    }

    @Test func highlightKeepsTheNameWhenNothingMatches() {
        for query in ["Kyo", "  "] {
            let parts = SearchHighlight("Nara Line", query: query)
            #expect([parts.prefix, parts.match, parts.suffix] == ["Nara Line", "", ""])
        }
    }

    @Test func statusLineCountsResults() {
        #expect(SearchStatusLine.summary(count: 1, query: "Kyo") == "1 result for “Kyo”")
        #expect(SearchStatusLine.summary(count: 4, query: "Kyo") == "4 results for “Kyo”")
        #expect(SearchStatusLine.searching("Kyo") == "Searching for “Kyo”…")
    }

    @Test func timelineSpreadsErasFromFirstToLast() {
        #expect((0..<8).map { TimelineEra.index(of: $0, count: 8) } == Array(0..<8))
        #expect((0..<3).map { TimelineEra.index(of: $0, count: 3) } == [0, 4, 7])
        #expect(TimelineEra.index(of: 0, count: 1) == 0)
    }

    @Test func interchangeRingGivesEachLineASliceAndEndsWhite() {
        let stops = InterchangeHub.ringStops(for: [.kyoto, .nara])
        #expect(stops.count == 6)
        #expect(stops.first?.location == 0)
        #expect(stops.last?.location == 1)
        #expect(stops[1].location == stops[2].location)
        #expect(stops[3].location == stops[4].location)
    }

    @Test func placeGridPairsCards() {
        #expect(PlaceGrid.rows(of: Place.nearKyoto).map(\.count) == [2, 2])
        #expect(PlaceGrid.rows(of: Array(Place.nearKyoto.prefix(3))).map(\.count) == [2, 1])
    }
}
