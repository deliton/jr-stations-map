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
        SearchResultRow(result: SearchResult.kyoLines[0], query: "Kyo") { picked.value = $0.id }.select()
        #expect(picked.value == "JR京都線")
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

    @Test func timelineSpreadsErasFromFirstToLast() {
        #expect((0..<8).map { TimelineEra.index(of: $0, count: 8) } == Array(0..<8))
        #expect((0..<3).map { TimelineEra.index(of: $0, count: 3) } == [0, 4, 7])
        #expect(TimelineEra.index(of: 0, count: 1) == 0)
    }

    @Test func interchangeRingGivesEachLineAnEqualSlice() {
        let stops = InterchangeHub.ringStops(for: [.kyoto, .nara])
        #expect(stops.map(\.location) == [0, 0.5, 0.5, 1])
        let colors = [RailLine.kyoto, .kyoto, .nara, .nara].map(\.color)
        #expect(stops.map(\.color) == colors)
    }

    @Test func interchangeRingUsesOneColorOnceAndNeverStaysEmpty() {
        let twin = RailLine(name: LocalizedText(japanese: "別", english: "Other"), color: RailLine.kyoto.color)
        #expect(InterchangeHub.ringColors(for: [.kyoto, twin]) == [RailLine.kyoto.color])
        #expect(InterchangeHub.ringStops(for: [.kyoto]).map(\.location) == [0, 1])
        #expect(InterchangeHub.ringColors(for: []) == [LineColor.fallback])
    }

    @Test func placeGridPairsCards() {
        #expect(PlaceGrid.rows(of: Place.nearKyoto).map(\.count) == [2, 2])
        #expect(PlaceGrid.rows(of: Array(Place.nearKyoto.prefix(3))).map(\.count) == [2, 1])
    }
}
