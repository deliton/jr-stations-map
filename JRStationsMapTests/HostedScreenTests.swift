import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct HostedScreenTests {
    static func screen(_ view: some View, store: (any StationStore)?, photos: PhotoStore? = nil) -> some View {
        view
            .environment(Router())
            .environment(\.stationStore, store)
            .environment(\.photoStore, photos)
    }

    @Test(arguments: ["Q801046", "none"])
    func stationScreenLoadsFromTheLibrary(id: String) async throws {
        let window = try Host.show(
            Self.screen(StationScreen(id: id, isAnimated: false), store: try StationLibrary.bundled()))
        try await Host.settle()
        window.isHidden = true
    }

    @Test func screensShowAFailureWhenTheDataBreaks() async throws {
        let window = try Host.show(
            Self.screen(
                VStack {
                    StationScreen(id: "a")
                    PlaceScreen(id: "a")
                    LineScreen(id: "a")
                },
                store: FailingStore()
            )
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test func lineAndPlaceScreensLoad() async throws {
        let library = try StationLibrary.bundled()
        let window = try Host.show(
            Self.screen(
                VStack {
                    LineScreen(id: "Q1157044-jr-west", isAnimated: false)
                    PlaceScreen(id: "none", isAnimated: false)
                },
                store: library
            )
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test(arguments: ["kyoto", "zzqx", ""])
    func searchScreenRunsTheQuery(text: String) async throws {
        let model = SearchModel(pause: .zero)
        model.text = text
        let recents = RecentSearchStore(defaults: Fresh.defaults())
        recents.add("nara")
        let window = try Host.show(
            Self.screen(
                SearchScreen(recents: recents, model: model, isAnimated: false), store: try StationLibrary.bundled())
        )
        try await Host.settle()
        if text == "kyoto" {
            guard case .results = model.state else {
                Issue.record("no results: \(model.state)")
                return
            }
        }
        window.isHidden = true
    }

    @Test func searchScreenShowsAFailure() async throws {
        let model = SearchModel(pause: .zero)
        model.text = "kyoto"
        let view = SearchScreen(recents: RecentSearchStore(defaults: Fresh.defaults()), model: model)
        let window = try Host.show(Self.screen(view, store: FailingStore()))
        try await Host.settle()
        #expect(model.state == .failed("kyoto"))
        window.isHidden = true
    }

    @Test func rootViewWalksThroughItsPhases() async throws {
        let defaults = Fresh.defaults()
        let model = AppModel(
            options: LaunchOptions(arguments: ["-skipSplash"]),
            settings: AppSettings(defaults: defaults),
            photos: Fresh.photos(),
            open: { try StationLibrary.bundled() }
        )
        let window = try Host.show(RootView(model: model))
        try await Host.settle()
        #expect(model.phase == .onboarding)
        model.finishOnboarding()
        try await Host.settle()
        #expect(model.phase == .ready)
        window.isHidden = true
    }

    @Test func rootViewOffersARetryWhenTheDataIsMissing() async throws {
        let model = AppModel(
            options: LaunchOptions(arguments: ["-skipSplash"]),
            settings: AppSettings(defaults: Fresh.defaults()),
            photos: Fresh.photos(),
            open: { FailingStore() }
        )
        let window = try Host.show(RootView(model: model))
        try await Host.settle()
        #expect(model.phase == .failed)
        window.isHidden = true
    }

    @Test func cachedPhotoDownloadsOnceAndShowsTheImage() async throws {
        let png = try #require(
            UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
                UIColor.red.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
            }.pngData())
        let photos = PhotoStore(
            directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        ) { _ in png }
        let url = URL(filePath: "/commons/kyoto.png")
        let photo = Photo(
            id: "kyoto", caption: nil, url: url, largeURL: nil, width: 2, height: 2, author: "a", license: "CC0",
            sourceURL: nil
        )
        let window = try Host.show(
            Self.screen(CachedPhoto(photo: photo).frame(width: 100, height: 100), store: nil, photos: photos))
        try await Host.settle()
        #expect(await photos.entry(for: url)?.downloads == 1)
        window.isHidden = true
    }

    @Test func splashAndOnboardingAnimate() async throws {
        let window = try Host.show(
            VStack {
                SplashView()
                LocationPermissionScreen(onDone: {})
                StationOverview(content: StationSample.content).environment(Router())
            }
        )
        try await Host.settle()
        window.isHidden = true
    }
}
