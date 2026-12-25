import Foundation
import Testing

@testable import JRStationsMap

@MainActor
struct AppModelTests {
    static let quick = LaunchOptions(arguments: ["-skipSplash"])

    func model(
        _ store: (any StationStore)?,
        defaults: UserDefaults = Fresh.defaults(),
        options: LaunchOptions = quick
    ) -> AppModel {
        AppModel(options: options, settings: AppSettings(defaults: defaults), photos: Fresh.photos()) {
            guard let store else { throw StationDatabaseError.open("missing") }
            return store
        }
    }

    @Test func aFirstLaunchAsksAboutLocation() async throws {
        let model = model(try StationLibrary.bundled())
        #expect(model.phase == .splash)
        await model.start()
        #expect(model.phase == .onboarding)
        #expect(model.store != nil)
        model.finishOnboarding()
        #expect(model.phase == .ready)
        #expect(model.settings.hasChosenLocation)
    }

    @Test func aLaterLaunchGoesStraightToTheMap() async throws {
        let defaults = Fresh.defaults()
        AppSettings(defaults: defaults).hasChosenLocation = true
        let model = model(try StationLibrary.bundled(), defaults: defaults)
        await model.start()
        #expect(model.phase == .ready)
    }

    @Test(arguments: [false, true])
    func unreadableDataFailsTheLaunch(opens: Bool) async {
        let model = model(opens ? FailingStore() : nil)
        await model.start()
        #expect(model.phase == .failed)
        #expect(model.store == nil)
    }

    @Test func aLaunchRouteOpensThatScreen() {
        let options = LaunchOptions(arguments: ["-route", "line/x"])
        let model = model(nil, options: options)
        #expect(model.router.path == [.line("x")])
        #expect(model.splashHold == Motion.splashHold)
    }

    @Test func aLaunchFlagDrawsThePhotosInsteadOfDownloadingThem() {
        let drawn = AppModel.live(options: LaunchOptions(arguments: ["-drawnPhotos"]))
        #expect(drawn.photos === DrawnPhoto.store)
        #expect(AppModel.live(options: Self.quick).photos !== DrawnPhoto.store)
    }

    @Test func liveModelUsesTheBundledData() async {
        let model = AppModel.live(options: Self.quick)
        await model.start()
        #expect(model.store != nil)
        #expect(model.splashHold == .zero)
    }
}
