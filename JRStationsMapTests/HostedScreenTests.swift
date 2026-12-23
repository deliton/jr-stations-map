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
            Self.screen(
                CachedPhoto(photo: photo, fallback: EmptyPhoto(icon: .train, size: 20)).frame(width: 100, height: 100),
                store: nil, photos: photos))
        try await Host.settle()
        #expect(await photos.entry(for: url)?.downloads == 1)
        window.isHidden = true
    }

    @Test func navigationShowsEveryRouteAndSearch() async throws {
        let router = Router(path: [.line("Q1157044-jr-west")])
        router.search()
        let library = try StationLibrary.bundled()
        let window = try Host.show(
            AppNavigation(router: router, recents: RecentSearchStore(defaults: Fresh.defaults()))
                .environment(\.stationStore, library)
        )
        try await Host.settle()
        window.isHidden = true
        let routes = try Host.show(
            Self.screen(
                VStack {
                    RouteScreen(route: .station("Q801046"))
                    RouteScreen(route: .place("none"))
                    RouteScreen(route: .line("Q1157044-jr-west"))
                },
                store: library
            )
        )
        try await Host.settle()
        routes.isHidden = true
    }

    @Test(arguments: [true, false])
    func placeScreenShowsAPlace(latest: Bool) async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(latest: latest))
        let window = try Host.show(Self.screen(PlaceScreen(id: "P1", isAnimated: false), store: library))
        try await Host.settle()
        #expect(try await library.place(id: "P1")?.stations.count == 1)
        window.isHidden = true
    }

    @Test func placeWithoutAFormalNameShowsItsName() async throws {
        let library = try StationLibrary(url: FixtureDatabase.make(latest: true))
        let place = try #require(try await library.place(id: "P1"))
        let bare = PlaceDetail(
            id: place.id, category: place.category, name: place.name, formalName: nil, city: nil,
            coordinate: place.coordinate, founded: nil, heightMeters: nil, heritage: nil, summary: nil, history: nil,
            notes: nil, website: nil
        )
        let content = PlaceContent(place: bare, stations: [])
        let window = try Host.show(Self.screen(PlaceOverview(content: content, isAnimated: false), store: nil))
        try await Host.settle()
        window.isHidden = true
    }

    @Test func creditsListTheDataSources() async throws {
        let window = try Host.show(
            Self.screen(
                VStack {
                    CreditsScreen(isAnimated: false)
                    RouteScreen(route: .credits)
                    HomeScreen()
                },
                store: try StationLibrary.bundled()
            )
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test(arguments: [Segment.history.id, Segment.explore.id])
    func stationTabsShowTheirSection(section: String) async throws {
        let window = try Host.show(
            StationOverview(content: StationSample.content, isAnimated: false, section: section).environment(Router())
        )
        try await Host.settle()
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
