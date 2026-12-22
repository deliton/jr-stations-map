import Foundation
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
struct StationWarmUpTests {
    static func pages(in view: UIView) -> [UICollectionView] {
        let own = (view as? UICollectionView).map { [$0] } ?? []
        return own + view.subviews.flatMap { pages(in: $0) }
    }

    @Test func theStationIsReadWhileTheSplashIsStillUp() async {
        let model = Box<AppModel?>(nil)
        let phases = Box<[AppPhase]>([])
        let store = FakeStationStore(onStation: {
            await MainActor.run { phases.value += [model.value?.phase].compactMap { $0 } }
        })
        let settings = AppSettings(defaults: Fresh.defaults())
        settings.hasChosenLocation = true
        let app = AppModel(options: AppModelTests.quick, settings: settings, photos: Fresh.photos()) { store }
        model.value = app
        await app.start()
        #expect(phases.value == [.splash])
        #expect(app.phase == .ready)
    }

    @Test func theSampleIsTheStationWhereTheMapOpens() async throws {
        let sample = try #require(await StationWarmUp.sample(from: try StationLibrary.bundled()))
        #expect(sample.detail.id == "Q801046")
        #expect(sample.detail.photos.count > 1)
        #expect(sample.detail.about != nil)
    }

    @Test func aBrokenStoreHasNoSample() async {
        #expect(await StationWarmUp.sample(from: FailingStore()) == nil)
        #expect(await StationWarmUp.sample(from: FakeStationStore(detail: nil)) == nil)
    }

    @Test func everyBundledFontIsMeasured() throws {
        let files = try #require(Bundle.main.object(forInfoDictionaryKey: "UIAppFonts") as? [String])
        let fonts = Set(files.map { $0.replacingOccurrences(of: ".ttf", with: "") })
        #expect(Set(StationWarmUp.oneStylePerFont().map(\.fontName)) == fonts)
        #expect(StationWarmUp.oneStylePerFont().count == fonts.count)
    }

    @Test(arguments: StationWarmUp.oneStylePerFont().map(\.fontName))
    func aBundledFontIsFoundByItsName(name: String) {
        let font = UIFont(descriptor: UIFontDescriptor(name: name, size: 14), size: 14)
        #expect(font.fontName == name)
    }

    @Test func longTextWrapsInTheMeasuredWidth() throws {
        let about = try #require(StationSample.kyoto.about).japanese
        let one = StationWarmUp.height(of: "駅", style: .body)
        #expect(one > 0)
        #expect(StationWarmUp.height(of: about + about + about, style: .body) > one * 2)
    }

    @Test func theStationPageIsLaidOutOffScreen() async throws {
        let sample = try #require(await StationWarmUp.sample(from: try StationLibrary.bundled()))
        let window = try #require(StationWarmUp.layOut(sample))
        #expect(window.isHidden)
        #expect(!window.isKeyWindow)
        let photos = try #require(Self.pages(in: window).first)
        #expect(photos.frame.width == StationWarmUp.page.width)
    }
}
