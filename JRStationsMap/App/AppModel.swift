import Foundation
import Observation

enum AppPhase: Equatable {
    case splash
    case onboarding
    case ready
    case failed
}

@MainActor
@Observable
final class AppModel {
    typealias Open = @Sendable () async throws -> any StationStore

    private(set) var phase: AppPhase = .splash
    private(set) var store: (any StationStore)?
    let router: Router
    let photos: PhotoStore
    let photoRetry = PhotoRetry()
    let settings: AppSettings
    let splashHold: Duration
    let location: LocationModel
    let recents: RecentSearchStore
    private let open: Open

    init(
        options: LaunchOptions, settings: AppSettings, photos: PhotoStore, location: LocationModel = LocationModel(),
        open: @escaping Open
    ) {
        self.settings = settings
        self.photos = photos
        self.open = open
        self.location = location
        recents = RecentSearchStore(defaults: settings.defaults)
        splashHold = options.splashHold
        router = Router(path: options.route.map { [$0] } ?? [])
    }

    static func live(options: LaunchOptions) -> AppModel {
        AppModel(
            options: options,
            settings: AppSettings(defaults: .standard),
            photos: options.drawsPhotos ? DrawnPhoto.store : PhotoDownload.liveStore(),
            open: { try StationLibrary.bundled() }
        )
    }

    func start() async {
        phase = .splash
        location.start()
        let open = open
        let clock = ContinuousClock()
        let drawn = clock.now + min(splashHold, .seconds(Motion.drawSeconds))
        let held = clock.now + splashHold
        async let opened = Self.read(open)
        try? await clock.sleep(until: drawn)
        let found = await opened
        if let sample = found?.sample {
            StationWarmUp.layOut(sample)
        }
        try? await clock.sleep(until: held)
        store = found?.store
        phase = store == nil ? .failed : (settings.hasChosenLocation ? .ready : .onboarding)
        await photos.purge()
    }

    func retry() {
        Task { await start() }
    }

    func finishOnboarding() {
        settings.hasChosenLocation = true
        phase = .ready
    }

    nonisolated static func read(_ open: Open) async -> (store: any StationStore, sample: StationContent?)? {
        guard let store = await check(open) else { return nil }
        let sample = await StationWarmUp.sample(from: store)
        if let sample {
            StationWarmUp.measureText(of: sample)
        }
        return (store, sample)
    }

    nonisolated static func check(_ open: Open) async -> (any StationStore)? {
        guard let store = try? await open(), (try? await store.dataset()) != nil else { return nil }
        return store
    }
}
