import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct ExploreTests {
    @Test func filtersListOnlyTheCategoriesAStationHas() {
        #expect(ExploreCatalog(places: ExploreSample.kyoto).filters == [.all, .temple, .view, .museum, .food])
        #expect(ExploreCatalog(places: ExploreSample.oneCategory).filters.isEmpty)
        #expect(ExploreCatalog(places: []).filters.isEmpty)
    }

    @Test func aFilterKeepsItsPlacesInTheStationsOrder() {
        let catalog = ExploreCatalog(places: ExploreSample.kyoto)
        #expect(catalog.places(for: .all).count == 8)
        #expect(catalog.places(for: .food).map(\.id) == ["osm:node/5504886325"])
        #expect(catalog.places(for: .view).map(\.id) == ["Q1201304"])
        #expect(catalog.places(for: .museum).map(\.id) == ["Q147286"])
        #expect(
            catalog.places(for: .temple).map(\.id) == ["Q910281", "Q795048", "Q11392320", "Q2166743", "Q714828"]
        )
    }

    @Test func historicSitesTakeTemplesShrinesCastlesAndGardens() {
        for category in [PlaceCategory.temple, .shrine, .castle, .garden] {
            #expect(PlaceFilter.temple.matches(category))
            #expect(!PlaceFilter.food.matches(category))
            #expect(category.tint == .history)
        }
        #expect(PlaceFilter.all.matches(.museum))
        #expect(!PlaceFilter.view.matches(.museum))
    }

    @Test func outingsHaveTheirOwnFilterAndRoadsideStationsCountAsFood() {
        for category in [PlaceCategory.park, .nature, .onsen, .leisure] {
            #expect(PlaceFilter.allCases.filter { $0.matches(category) } == [.all, .leisure])
            #expect(category.tint == .sights)
        }
        #expect(PlaceFilter.allCases.filter { $0.matches(.roadside) } == [.all, .food])
        #expect(PlaceFilter.allCases.filter { $0.matches(.historic) } == [.all, .temple])
    }

    @Test func aStationWithOutingsShowsTheLeisureFilter() {
        let catalog = ExploreCatalog(places: ExploreSample.outings)
        #expect(catalog.filters == [.all, .leisure, .food])
        #expect(catalog.places(for: .leisure).map(\.id) == ["Q11528535", "Q5375437", "Q3070802"])
        #expect(catalog.places(for: .food).map(\.id) == ["Q126123721"])
    }

    @Test func everyCategoryHasItsOwnTag() async throws {
        let known: [PlaceCategory] = [.temple, .shrine, .castle, .garden, .view, .food, .museum]
        let categories = known + PlaceCategory.outings
        let window = try Host.show(VStack { ForEach(categories, id: \.self) { CategoryTag(category: $0) } })
        try await Host.settle()
        window.isHidden = true
    }

    @Test func aWalkShowsMinutesAndMetres() throws {
        let tower = try #require(ExploreCatalog(places: ExploreSample.kyoto).places.first)
        #expect(tower.category == .view)
        #expect(tower.distances == [.walk(minutes: 4), .meters(222)])
        #expect(tower.note == nil)
        #expect(tower.icon == .walker)
        #expect(tower.photo == nil)
    }

    @Test func aRideShowsStopsAndTheWalkFromThatStation() throws {
        let inari = try #require(ExploreCatalog(places: ExploreSample.kyoto).places.last)
        #expect(inari.category == .shrine)
        #expect(inari.distances == [.stops(2)])
        #expect(inari.note == LocalizedText(japanese: "稲荷駅から徒歩4分", english: "4 min walk from Inari Station"))
        #expect(inari.icon == .train)
    }

    @Test func aRideWithoutAStationNameHasNoNote() {
        #expect(Place.note(for: ExploreSample.place(ExploreSample.tofukuji, stops: 1)) == nil)
    }

    @Test func aFerryShowsTheCrossingAndNoWalk() throws {
        let shrine = try #require(ExploreCatalog(places: ExploreSample.byFerry).places.first)
        #expect(shrine.distances == [.ferry(minutes: 10)])
        #expect(shrine.note == nil)
        #expect(shrine.icon == .ferry)
    }

    @Test func onlyStopsCountAsARide() {
        #expect(!TravelDistance.ferry(minutes: 10).isRide)
        #expect(!TravelDistance.stops(1).isFerry)
        #expect(TravelDistance.stops(1).isRide)
        #expect(!TravelDistance.walk(minutes: 3).isRide)
        #expect(!TravelDistance.inStation.isRide)
        _ = TravelDistance.joined([])
        _ = TravelDistance.joined([.walk(minutes: 3), .meters(200)])
    }

    @Test func tappingACardOpensItsPlace() throws {
        let opened = Box<[Route]>([])
        let section = ExploreSection(places: ExploreSample.kyoto) { opened.value.append($0) }
        let tower = try #require(section.catalog.places.first)
        section.open(tower)
        #expect(opened.value == [.place("Q1201304")])
    }

    @Test func everyStateRenders() async throws {
        let window = try Host.show(
            ScrollView {
                VStack {
                    ExploreSection(places: ExploreSample.kyoto) { _ in }
                    ExploreSection(places: ExploreSample.kyoto, filter: .food) { _ in }
                    ExploreSection(places: ExploreSample.oneCategory) { _ in }
                    ExploreSection(places: []) { _ in }
                    ExplorePreview(filter: .temple) { _ in }
                }
            }
            .environment(\.locale, Locale(identifier: "ja_JP"))
        )
        try await Host.settle()
        window.isHidden = true
    }
}
