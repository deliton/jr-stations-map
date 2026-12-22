import Foundation
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct ScreenCreditsTests {
    static let photo = CreditsSample.photo

    static func placePhoto(_ id: String) -> Photo {
        Photo(
            id: id, caption: nil, url: URL(filePath: "/\(id)"), largeURL: nil, width: 4, height: 3,
            author: "Place author", license: "CC BY 4.0", sourceURL: nil
        )
    }

    static var placesWithPhotos: [PlaceSummary] {
        var temple = ExploreSample.place(ExploreSample.walking[2])
        temple.photo = placePhoto("temple.jpg")
        var food = ExploreSample.place(ExploreSample.walking[1])
        food.photo = photo
        return [temple, food]
    }

    @Test func eachPhotoAndArticleIsCreditedOnce() {
        let credits = ScreenCredits(
            photos: [Self.photo, Self.photo],
            sources: [StationSample.source, StationSample.source, HistorySample.stationSource],
            places: Self.placesWithPhotos
        )
        #expect(credits.photos.map(\.id) == [Self.photo.id, "temple.jpg"])
        #expect(credits.sources.map(\.title) == ["下京区", "京都駅"])
        #expect(credits.openStreetMap)
        #expect(!credits.isEmpty)
        #expect(credits.lines.map(\.kind) == [.photo, .photo, .text, .text, .openStreetMap])
    }

    @Test func openStreetMapIsCreditedOnlyForItsPlaces() {
        let wikidata = ExploreSample.walking.filter { !$0.id.hasPrefix("osm:") }.map { ExploreSample.place($0) }
        #expect(!ScreenCredits(places: wikidata).openStreetMap)
        #expect(ScreenCredits(places: wikidata).isEmpty)
        #expect(ScreenCredits(places: ExploreSample.kyoto).openStreetMap)
        #expect(ScreenCredits().isEmpty)
    }

    @Test func articlesWithoutALinkAreKeptApartByTitle() {
        let first = Self.bareSource(title: "A")
        let second = Self.bareSource(title: "B")
        #expect(ScreenCredits(sources: [first, second, first]).sources == [first, second])
    }

    @Test func theOverviewCreditsTheAboutTextAndTheTownFact() {
        let content = StationSample.content
        let overview = content.credits(for: Segment.overview.id)
        #expect(overview.sources.map(\.title) == ["京都駅", "下京区"])
        #expect(!overview.openStreetMap)

        let withoutAbout = StationContent(
            detail: StationScreenTests.bare, lines: [], fact: nil, history: HistorySample.kyoto, places: []
        )
        #expect(withoutAbout.credits(for: Segment.overview.id).isEmpty)
    }

    @Test func historyAndExploreCreditWhatTheyShow() {
        let content = StationContent(
            detail: StationSample.kyoto, lines: [], fact: nil, history: HistorySample.kyoto,
            places: Self.placesWithPhotos
        )
        let history = content.credits(for: Segment.history.id)
        #expect(history.sources.map(\.title) == ["京都駅", "下京区"])
        #expect(history.photos.isEmpty)

        let explore = content.credits(for: Segment.explore.id)
        #expect(explore.sources.isEmpty)
        #expect(explore.photos.count == 2)
        #expect(explore.openStreetMap)
    }

    @Test func aPhotoCreditedTwiceUnderAnotherFileIsListedOnce() {
        let copy = Photo(
            id: "copy.jpg", caption: nil, url: URL(filePath: "/copy.jpg"), largeURL: nil, width: 4, height: 3,
            author: Self.photo.author, license: Self.photo.license, sourceURL: Self.photo.sourceURL
        )
        #expect(ScreenCredits(photos: [Self.photo, copy]).photos.map(\.id) == [Self.photo.id])
    }

    @Test func eachLineLinksItsSourceAndLicence() throws {
        let photo = CreditLine(photo: Self.photo)
        #expect(String(photo.name.characters) == "Wikimedia Commons user")
        #expect(Self.url(of: photo.license) == Self.photo.sourceURL)
        let text = CreditLine(source: StationSample.source)
        #expect(String(text.name.characters) == "下京区")
        #expect(Self.url(of: text.name) == StationSample.source.url)
        #expect(Self.url(of: text.license) == StationSample.source.licenseURL)
        #expect(String(text.license.characters) == "CC\u{00A0}BY-\u{2060}SA\u{00A0}4.0")
        let osm = CreditLine.openStreetMap
        #expect(Self.url(of: osm.name) == ScreenCredits.openStreetMapCopyright)
        #expect(Self.url(of: osm.license) == ScreenCredits.openDatabaseLicense)
        let bare = CreditLine(source: Self.bareSource(title: "A"))
        #expect(Self.url(of: bare.name) == nil)
        #expect(Self.url(of: bare.license) == nil)
    }

    @Test func thePlaceCreditsItsPhotosArticleAndOpenStreetMap() {
        let toji = PlaceSample.place.credits
        #expect(toji.photos.map(\.id) == ["Toji-1.jpg", "Toji-3.jpg", "Toji-5.jpg"])
        #expect(toji.sources == PlaceSample.place.sources)
        var osm = PlaceSample.place
        osm.dataSource = PlaceDetail.openStreetMapSource
        #expect(osm.credits.openStreetMap)
        #expect(!toji.openStreetMap)
    }

    @Test func lineShapesAreCreditedWithTheirLicence() {
        let credits = ScreenCredits(lineShapes: true)
        #expect(!credits.isEmpty)
        #expect(credits.lines.map(\.kind) == [.lineShapes])
        #expect(Self.url(of: CreditLine.lineShapes.license) == ScreenCredits.lineShapesLicense)
        #expect(ScreenCredits(lineShapes: false).isEmpty)
        let both = ScreenCredits(openStreetMap: true, lineShapes: true)
        #expect(both.lines.map(\.kind) == [.openStreetMap, .lineShapes])
    }

    @Test func theFooterOpensAndClosesAndRendersNothingWhenEmpty() async throws {
        let window = try Host.show(
            VStack {
                CreditsFooter(credits: CreditsSample.all)
                CreditsFooter(credits: CreditsSample.all, isOpen: true)
                CreditsFooter(credits: ScreenCredits(sources: [Self.bareSource(title: "A")]), isOpen: true)
                CreditsFooter(credits: ScreenCredits(photos: [Self.placePhoto("bare.jpg")]), isOpen: true)
                CreditsFooter(credits: ScreenCredits())
            }
        )
        try await Host.settle()
        CreditsFooter(credits: CreditsSample.all).toggle()
        window.isHidden = true
    }

    @Test(arguments: [
        ("出典", "Credits"),
        ("写真：%@ · %@", "Photo: %1$@ · %2$@"),
        ("文章：ウィキペディア「%@」の要約 · %@", "Text: adapted from Wikipedia “%1$@” · %2$@"),
        ("場所のデータ：%@（%@）", "Place data: %1$@ (%2$@)"),
        ("路線の形：国土数値情報（鉄道データ）（国土交通省）を加工 · %@", "Line shapes: MLIT 国土数値情報, processed · %@"),
    ])
    func footerTextIsTranslated(key: String, english: String) throws {
        let bundle = try AppStrings.bundle("en")
        #expect(bundle.localizedString(forKey: key, value: "missing", table: nil) == english)
    }

    static func url(of string: AttributedString) -> URL? {
        string.runs.first?[AttributeScopes.FoundationAttributes.LinkAttribute.self]
    }

    static func bareSource(title: String) -> TextSource {
        TextSource(
            id: title, title: title, url: nil, historyURL: nil, license: "CC BY-SA 4.0", licenseURL: nil,
            notice: StationSample.source.notice
        )
    }
}
