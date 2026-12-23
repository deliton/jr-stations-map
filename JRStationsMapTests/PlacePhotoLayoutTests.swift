import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct PlacePhotoLayoutTests {
    static let screenWidth: CGFloat = 393
    static let thumb = CGSize(width: 82, height: 61.5)
    static let bigPhotoHeight = screenWidth * 3 / 4

    struct Row {
        let contentWidth: Double
        let offset: Double
    }

    struct Shown {
        let size: CGSize
        let row: Row?
        let scrollFrames: [CGRect]
    }

    static func scrollViews(in view: UIView) -> [UIScrollView] {
        let own = (view as? UIScrollView).map { [$0] } ?? []
        return own + view.subviews.flatMap { scrollViews(in: $0) }
    }

    static func row(in view: UIView) -> Row? {
        scrollViews(in: view).first { $0.bounds.height > 0 && $0.bounds.height < 100 }
            .map { Row(contentWidth: $0.contentSize.width, offset: $0.contentOffset.x) }
    }

    static func isClose(_ size: CGSize, _ width: CGFloat, _ height: CGFloat) -> Bool {
        abs(size.width - width) < 0.5 && abs(size.height - height) < 0.5
    }

    func waitForDownloads(_ count: Int, in store: PhotoStore) async throws {
        for _ in 0..<50 {
            if await store.entries.count >= count { return }
            try await Task.sleep(for: .milliseconds(100))
        }
        Issue.record("the photos did not load")
    }

    func rowOffset(in window: UIWindow, near target: Double) async throws -> Double {
        let root = try #require(window.rootViewController?.view)
        for _ in 0..<50 {
            if let row = Self.row(in: root), abs(row.offset - target) < 1 { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        return try #require(Self.row(in: root), "the thumbnails scroll").offset
    }

    func show(_ view: some View, loading photos: [Photo]) async throws -> Shown {
        let store = PhotoStore(
            directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),
            fetch: DrawnPhoto.fetch
        )
        let size = Box(CGSize.zero)
        let window = try Host.show(
            view
                .onGeometryChange(for: CGSize.self, of: { $0.size }, action: { size.value = $0 })
                .environment(Router())
                .environment(\.photoStore, store)
        )
        try await waitForDownloads(Set(photos.map(\.url)).count, in: store)
        try await Host.settle()
        let root = try #require(window.rootViewController?.view)
        let frames = Self.scrollViews(in: root).map { $0.convert($0.bounds, to: nil) }
        let shown = Shown(size: size.value, row: Self.row(in: root), scrollFrames: frames.filter { !$0.isEmpty })
        window.isHidden = true
        return shown
    }

    @Test(arguments: DrawnPhoto.shapes)
    func aLoadedPhotoTakesOnlyTheRoomItIsOffered(shape: CGSize) async throws {
        let photos = PlacePhotoSample.photos([shape])
        let shown = try await show(
            CachedPhoto(photo: photos[0], fallback: EmptyPhoto(icon: .train, size: 88))
                .aspectRatio(4 / 3, contentMode: .fit),
            loading: photos)
        #expect(Self.isClose(shown.size, Self.screenWidth, Self.bigPhotoHeight), "\(shown.size)")
    }

    @Test(arguments: DrawnPhoto.shapes)
    func aThumbnailKeepsItsSizeWhateverThePhoto(shape: CGSize) async throws {
        let photos = PlacePhotoSample.photos([shape])
        let shown = try await show(
            PlacePhotoThumb(photo: photos[0], icon: .temple, index: 0, total: 1, selection: .constant(0)),
            loading: photos)
        #expect(Self.isClose(shown.size, Self.thumb.width, Self.thumb.height), "\(shown.size)")
    }

    @Test(arguments: DrawnPhoto.shapes)
    func oneBigPhotoIsAlwaysFourByThree(shape: CGSize) async throws {
        let photos = PlacePhotoSample.photos([shape])
        let shown = try await show(PlacePhotoCarousel(photos: photos), loading: photos)
        #expect(Self.isClose(shown.size, Self.screenWidth, Self.bigPhotoHeight), "\(shown.size)")
    }

    @Test(arguments: PlaceCategory.allCases)
    func aPlaceWithoutPhotosKeepsTheSameRoom(category: PlaceCategory) async throws {
        let shown = try await show(PlacePhotoCarousel(photos: [], emptyIcon: category.icon), loading: [])
        #expect(Self.isClose(shown.size, Self.screenWidth, Self.bigPhotoHeight), "\(shown.size)")
        #expect(shown.scrollFrames.isEmpty, "\(shown.scrollFrames)")
    }

    @Test(arguments: DrawnPhoto.shapes)
    func theStationPhotoStaysInsideTheScreen(shape: CGSize) async throws {
        let photos = PlacePhotoSample.photos([shape])
        let shown = try await show(StationPhotoHero(photos: photos), loading: photos)
        #expect(Self.isClose(shown.size, Self.screenWidth, 260), "\(shown.size)")
    }

    @Test(arguments: [2, 5])
    func thePagedStationPhotosFillTheirBoxAndNoMore(count: Int) async throws {
        let photos = PlacePhotoSample.photos(Array(PlacePhotoSample.mixed.prefix(count)))
        let shown = try await show(StationPhotoHero(photos: photos), loading: Array(photos.prefix(1)))
        #expect(Self.isClose(shown.size, Self.screenWidth, 260), "\(shown.size)")
        let pages = try #require(shown.scrollFrames.first { $0.height > 100 }, "\(shown.scrollFrames)")
        #expect(Self.isClose(pages.size, Self.screenWidth, 260), "\(shown.scrollFrames)")
    }

    @Test(arguments: [2, 4, 5, 8])
    func thePhotosStayAsWideAsTheScreen(count: Int) async throws {
        let photos = PlacePhotoSample.photos(Array(PlacePhotoSample.mixed.prefix(count)))
        let shown = try await show(PlacePhotoCarousel(photos: photos), loading: photos)
        let height = Self.bigPhotoHeight + Space.pt12 + Self.thumb.height
        #expect(Self.isClose(shown.size, Self.screenWidth, height), "\(shown.size)")
    }

    @Test(arguments: [2, 5])
    func everyPageOfTheBigPhotoFillsItsBoxAndNoMore(count: Int) async throws {
        let photos = PlacePhotoSample.photos(Array(PlacePhotoSample.mixed.prefix(count)))
        let shown = try await show(PlacePhotoCarousel(photos: photos), loading: photos)
        let pages = try #require(shown.scrollFrames.first { $0.height > 100 }, "\(shown.scrollFrames)")
        #expect(Self.isClose(pages.size, Self.screenWidth, Self.bigPhotoHeight), "\(shown.scrollFrames)")
    }

    @Test(arguments: ["Q11592098", "Q5771293"], ["en_US", "ja_JP"])
    func aPlaceWithFivePhotosAndALongNameStaysInsideTheWindow(id: String, language: String) async throws {
        let library = try StationLibrary.bundled()
        let photos = try #require(try await library.place(id: id)?.photos)
        #expect(photos.count == 5)
        let page = NavigationStack { PlaceScreen(id: id, isAnimated: false) }
            .environment(\.stationStore, library)
            .environment(\.locale, Locale(identifier: language))
        let shown = try await show(page, loading: photos)
        let screen = try #require(shown.scrollFrames.first)
        #expect(abs(screen.minX) < 0.5, "\(shown.scrollFrames)")
        for frame in shown.scrollFrames {
            #expect(frame.width < Self.screenWidth + 0.5, "\(shown.scrollFrames)")
        }
    }

    @Test(arguments: [(0, 0.0), (3, 130.5), (7, 351.0)])
    func theRowScrollsToTheSelectedThumbnail(selected: Int, offset: Double) async throws {
        let photos = PlacePhotoSample.photos(PlacePhotoSample.mixed)
        let shown = try await show(PlacePhotoCarousel(photos: photos, selected: selected), loading: photos)
        let row = try #require(shown.row, "the thumbnails scroll")
        #expect(abs(row.contentWidth - 744) < 1, "\(row)")
        #expect(abs(row.offset - offset) < 1, "\(row)")
    }

    @Test func theRowFollowsWhenThePhotoChanges() async throws {
        let selection = ThumbSelection()
        let photos = PlacePhotoSample.photos(PlacePhotoSample.mixed)
        let window = try Host.show(ThumbHarness(photos: photos, selection: selection))
        try await Host.settle()
        let start = try await rowOffset(in: window, near: 0)
        #expect(abs(start) < 1, "\(start)")
        selection.index = 3
        let moved = try await rowOffset(in: window, near: 130.5)
        #expect(abs(moved - 130.5) < 1, "\(moved)")
        window.isHidden = true
    }

    @Test func theDrawnStoreDrawsAPhotoItHasNotSeen() async throws {
        let url = URL(filePath: "/drawn/\(UUID().uuidString)/300x600.png")
        let photo = try #require(UIImage(data: try await DrawnPhoto.store.data(for: url)))
        #expect(photo.size == DrawnPhoto.tall)
    }

    @Test func drawnPhotosTakeTheirShapeFromTheAddress() async throws {
        let named = try #require(UIImage(data: try await DrawnPhoto.fetch(DrawnPhoto.url(DrawnPhoto.wide))))
        #expect(named.size == DrawnPhoto.wide)
        let other = try #require(URL(string: "https://example.org/960px-Toji.jpg"))
        #expect(DrawnPhoto.shapes.contains(DrawnPhoto.size(for: other)))
        #expect(throws: CocoaError.self) { try DrawnPhoto.png(.zero) }
    }
}

@Observable
private final class ThumbSelection {
    var index = 0
}

private struct ThumbHarness: View {
    let photos: [Photo]
    @Bindable var selection: ThumbSelection

    var body: some View {
        PlacePhotoThumbs(photos: photos, icon: .temple, selection: $selection.index)
    }
}
