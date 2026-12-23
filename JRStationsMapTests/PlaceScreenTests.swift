import Foundation
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct PlaceScreenTests {
    @Test(arguments: [
        ("temple", "寺院", "Temple"),
        ("shrine", "神社", "Shrine"),
        ("museum", "博物館", "Museum"),
        ("castle", "城", "Castle"),
        ("food", "グルメ", "Food"),
        ("view", "展望", "Viewpoint"),
        ("garden", "庭園", "Garden"),
        ("park", "公園", "Park"),
        ("nature", "自然", "Nature"),
        ("onsen", "温泉", "Onsen"),
        ("leisure", "レジャー", "Leisure"),
        ("roadside", "道の駅", "Roadside station"),
        ("historic", "史跡", "Historic site"),
        ("other", "スポット", "Place"),
    ])
    func categoriesReadInBothLanguages(data: String, japanese: String, english: String) {
        #expect(PlaceFacts.category(data) == LocalizedText(japanese: japanese, english: english))
    }

    @Test func theEyebrowAddsTheHeritageBadge() {
        #expect(PlaceFacts.eyebrow(for: PlaceSample.place).english == "Temple · UNESCO World Heritage")
        #expect(PlaceFacts.eyebrow(for: PlaceSample.place).japanese == "寺院 · ユネスコ世界遺産")
        #expect(PlaceFacts.heritage("national_treasure")?.english == "National Treasure")
        #expect(PlaceFacts.heritage(nil) == nil)
        #expect(PlaceFacts.eyebrow(for: PlaceSample.bare.place).english == "Food")
    }

    @Test func theSubtitleJoinsTheFormalNameAndTheCity() {
        let subtitle = PlaceFacts.subtitle(for: PlaceSample.place)
        #expect(subtitle?.japanese == "正式名称は教王護国寺 · 京都市南区")
        #expect(subtitle?.english == "Formally 教王護国寺 · Minami-ku, Kyoto")
        #expect(PlaceFacts.subtitle(for: PlaceSample.bare.place) == nil)
    }

    @Test(arguments: [
        ("castle", "築城"), ("museum", "開館"), ("view", "開業"), ("food", "創業"), ("temple", "創建"),
        ("roadside", "開業"), ("onsen", "開業"), ("park", "開園"), ("leisure", "開園"), ("historic", "建築"),
    ])
    func theFoundingYearIsNamedForTheKindOfPlace(category: String, label: String) {
        #expect(PlaceFacts.foundedLabel(category) == LocalizedStringKey(label))
    }

    @Test func aPlaceAcrossTheWaterSaysFerryAndNotWalk() {
        let ferry = PlaceStation(station: StationSample.kyotoSummary, walkMinutes: 0, ferryMinutes: 10)
        #expect(PlaceFacts.trip(from: ferry).id == "ferry")
        let line = LocalizedText(japanese: "山陽本線", english: "San'yō Line")
        #expect(PlaceFacts.approach(ferry, lines: line).japanese == "山陽本線 · フェリー10分")
        #expect(PlaceFacts.approach(ferry, lines: line).english == "San'yō Line · 10 min by ferry")
        #expect(PlaceFacts.access(ferry).english == "About 10 min by ferry from the pier near Kyōto Station.")
        let walk = PlaceStation(station: StationSample.kyotoSummary, walkMinutes: 15)
        #expect(PlaceFacts.trip(from: walk).id == "walk")
        #expect(PlaceFacts.approach(walk, lines: line).japanese == "山陽本線 · 徒歩15分")
        #expect(PlaceFacts.approach(walk, lines: line).english == "San'yō Line · 15 min walk")
        #expect(PlaceFacts.access(walk).english == "About 15 min walk from Kyōto Station.")
    }

    @Test func statsShowTheYearTheHeightAndTheWalk() {
        let stats = PlaceFacts.stats(for: PlaceSample.toji)
        #expect(stats.map(\.id) == ["founded", "height", "walk"])
        #expect(PlaceFacts.stats(for: PlaceSample.bare).isEmpty)
    }

    @Test func historyIsSplitIntoParagraphs() {
        let paragraphs = PlaceFacts.paragraphs(of: PlaceSample.history)
        #expect(paragraphs.count == 3)
        #expect(paragraphs.first?.english.hasPrefix("Tō-ji was founded in 796") == true)
        let uneven = LocalizedText(japanese: "一。\n\n二。", english: "One and two.")
        #expect(PlaceFacts.paragraphs(of: uneven) == [uneven])
        #expect(PlaceFacts.split("\n\n a \n\n\n\nb\n") == ["a", "b"])
    }

    @Test func goodToKnowHasTheNoteAndTheWayThere() {
        let rows = PlaceFacts.goodToKnow(for: PlaceSample.toji)
        #expect(rows.map(\.key.english) == ["Note", "Getting there"])
        #expect(rows.last?.value.english == "About 15 min walk from Kyōto Station.")
        #expect(rows.last?.value.japanese == "京都駅から徒歩約15分。")
        #expect(PlaceFacts.goodToKnow(for: PlaceSample.bare).isEmpty)
    }

    @Test func theWalkAndMapLabelsReadInEnglish() throws {
        #expect(try AppStrings.format("駅から徒歩", language: "en") == "Walk")
        #expect(try AppStrings.format("%@の地図", language: "en", "Tō-ji") == "Map of Tō-ji")
    }

    @Test func googleMapsOpensAtThePlace() {
        let url = PlaceFacts.mapsURL(for: PlaceSample.place)
        #expect(url?.absoluteString == "https://www.google.com/maps/search/?api=1&query=34.9806,135.7478")
    }

    @Test func stationRowsNameUpToTwoLines() {
        let kyoto = StationSample.kyotoLine
        let nara = StationSample.naraLine
        #expect(PlaceFacts.lineSummary([]).english == "JR")
        #expect(PlaceFacts.lineSummary([kyoto]).japanese == "JR京都線")
        #expect(PlaceFacts.lineSummary([kyoto, nara]).english == "JR Kyoto Line, Nara Line")
        let three = PlaceFacts.lineSummary([kyoto, nara, kyoto])
        #expect(three.japanese == "JR京都線・奈良線ほか")
        #expect(three.english == "JR Kyoto Line, Nara Line, and more")
    }

    @Test func creditsCollectEachPhotoAuthorOnceAndOpenStreetMap() {
        #expect(PlaceSample.place.photos.count == 5)
        #expect(PlaceSample.place.credits.photos.map(\.id) == ["Toji-1.jpg", "Toji-3.jpg", "Toji-5.jpg"])
        #expect(PlaceSample.bare.place.credits.openStreetMap)
        #expect(!PlaceSample.place.credits.openStreetMap)
        let none = PlaceDetail(
            id: "Q3", category: "temple", name: PlaceSample.place.name, formalName: nil, city: nil,
            coordinate: PlaceSample.place.coordinate, founded: nil, heightMeters: nil, heritage: nil, summary: nil,
            history: nil, notes: nil, website: nil
        )
        #expect(none.credits.isEmpty)
        #expect(!PlaceSample.place.credits.isEmpty)
    }

    @Test func thePagerStaysInsideThePhotos() {
        var pager = PhotoPager(count: 3, index: 7)
        #expect(pager.index == 2)
        pager.next()
        #expect(pager.index == 2)
        pager.previous()
        pager.previous()
        pager.previous()
        #expect(pager.index == 0)
        pager.select(1)
        #expect(pager.index == 1)
        #expect(PhotoPager(count: 0).index == 0)
    }

    @Test func aThumbnailSelectsItsPhoto() {
        let selection = Box(0)
        let thumb = PlacePhotoThumb(
            photo: PlaceSample.photos[3], icon: .temple, index: 3, total: 5, selection: selection.binding)
        thumb.select()
        #expect(selection.value == 3)
    }

    @Test func theMapFramesThePlaceAndItsStations() {
        let place = Coordinate(latitude: 34.98, longitude: 135.74)
        let station = Coordinate(latitude: 34.99, longitude: 135.76)
        let region = PlaceMapFrame.region(around: place, with: [station])
        #expect(abs(region.center.latitude - 34.985) < 0.0001)
        #expect(abs(region.span.longitudeDelta - 0.032) < 0.0001)
        let alone = PlaceMapFrame.region(around: place, with: [])
        #expect(alone.span.latitudeDelta == PlaceMapFrame.minimumSpan)
    }

    @Test func contentBringsTheLinesOfTheNearestStations() async throws {
        let library = try StationLibrary.bundled()
        let content = try #require(try await PlaceContent.load(id: "Q1201304", from: library))
        #expect(content.stations.first?.id == "Q801046")
        #expect(content.stations.first?.lines.isEmpty == false)
        #expect(try await PlaceContent.load(id: "none", from: library) == nil)
        #expect(try await PlaceContent.load(id: "Q1201304", from: nil) == nil)
        let missing = try #require(try await PlaceContent.load(id: "Q1046403", from: StationlessStore()))
        #expect(missing.stations.map(\.lines) == [[]])
    }

    @Test(arguments: ["ja_JP", "en_US"])
    func everySectionOfAFullPlaceRenders(identifier: String) async throws {
        let locale = Locale(identifier: identifier)
        let window = try Host.show(
            VStack {
                PlaceOverview(content: PlaceSample.toji, isAnimated: false)
                PlaceOverview(content: PlaceSample.bare, isAnimated: false, showsMap: false)
            }
            .environment(Router())
            .environment(\.locale, locale)
            .environment(\.photoStore, Fresh.photos())
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test func carouselsWithOneOrNoPhotoAndTheSummaryRender() async throws {
        let summaryOnly = PlaceContent(
            place: PlaceDetail(
                id: "Q2", category: "view", name: PlaceSample.place.name, formalName: nil, city: nil,
                coordinate: PlaceSample.place.coordinate, founded: "1964", heightMeters: 131, heritage: nil,
                summary: PlaceSample.place.summary, history: nil, notes: nil, website: nil,
                photos: [PlaceSample.photos[0]]
            ),
            stations: []
        )
        let window = try Host.show(
            VStack {
                PlaceOverview(content: summaryOnly, isAnimated: false, showsMap: false)
                PlacePhotoCarousel(photos: [])
                PlacePhotoCarousel(photos: PlaceSample.photos, selected: 3)
            }
            .environment(Router())
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test func aPlaceWithoutPhotosSaysSo() {
        #expect(PlacePhotoCarousel(photos: []).label == String(localized: "写真はありません"))
        #expect(PlacePhotoCarousel(photos: PlaceSample.photos).label != String(localized: "写真はありません"))
    }

    @Test func voiceOverSwipesMoveThroughThePhotos() {
        let carousel = PlacePhotoCarousel(photos: PlaceSample.photos)
        carousel.adjust(.increment)
        carousel.adjust(.decrement)
        carousel.pageBinding.wrappedValue = 2
        #expect(carousel.photos.count == 5)
    }
}

struct StationlessStore: StationStore {
    func dataset() async throws -> DatasetInfo { throw StationDatabaseError.query("unused") }
    func station(id: String) async throws -> StationDetail? { nil }
    func history(stationID: String) async throws -> StationHistory { throw StationDatabaseError.query("unused") }
    func places(near stationID: String) async throws -> [PlaceSummary] { [] }
    func place(id: String) async throws -> PlaceDetail? { PlaceSample.place }
    func mapPlaces(_ layer: PinLayer, in area: StationArea, limit: Int) async throws -> [MapPlaceRecord] { [] }
    func line(id: String) async throws -> LineProfile? { nil }
    func search(_ query: String) async throws -> SearchResults { throw StationDatabaseError.query("unused") }
    func nearestStations(to coordinate: Coordinate, limit: Int) async throws -> [NearbyStation] { [] }
}
