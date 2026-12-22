import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct HistoryScreenTests {
    @Test func everyPartOfTheHistoryTabRenders() async throws {
        let window = try Host.show(
            ScrollView {
                VStack {
                    StationHistorySection(page: HistorySample.page, isAnimated: false, onNearby: {})
                    StationHistorySection(
                        page: HistoryPage(history: HistorySample.plain, station: HistoryPageTests.kyoto)
                    )
                    StationHistorySection(
                        page: HistoryPage(history: HistorySample.empty, station: HistoryPageTests.kyoto)
                    )
                }
            }
            .environment(\.locale, Locale(identifier: "en"))
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test func aCuriosityOpensAndCloses() async throws {
        let curiosity = try #require(HistorySample.page.curiosities.first)
        let card = CuriosityCard(curiosity: curiosity, isOpen: true)
        card.toggle()
        let window = try Host.show(
            VStack {
                card
                CuriosityCard(curiosity: curiosity)
            }
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test func theNearbyButtonOpensTheExploreTab() async throws {
        let content = StationContent(
            detail: StationSample.kyoto, lines: [], fact: nil, history: HistorySample.kyoto,
            places: ExploreSample.kyoto
        )
        let overview = StationOverview(content: content, isAnimated: false, section: Segment.history.id)
        overview.showExplore()
        let window = try Host.show(overview.environment(Router()))
        try await Host.settle()
        window.isHidden = true
    }

    @Test(arguments: [
        ("年表", "Timeline"),
        ("豆知識", "Curiosities"),
    ])
    func headingsAreTranslated(key: String, english: String) throws {
        let bundle = try AppStrings.bundle("en")
        #expect(bundle.localizedString(forKey: key, value: "missing", table: nil) == english)
    }

    @Test(arguments: [
        ("textBody", "surface"), ("textSecondary", "surface"), ("textSecondary", "bgPage"), ("ink", "surface"),
        ("ink", "bgPage"), ("historyText", "surface"), ("historyOnDark", "inkSurface"), ("onDark", "inkSurface"),
        ("onDarkSecondary", "inkSurface"), ("onDarkBody", "inkSurface"), ("timelineYear1", "surface"),
        ("timelineYear2", "surface"), ("timelineYear3", "surface"), ("timelineYear4", "surface"),
        ("timelineYear5", "surface"), ("timelineYear6", "surface"), ("timelineYear7", "surface"),
        ("timelineYear8", "surface"),
    ])
    func historyTextHasEnoughContrast(text: String, ground: String) {
        for style in [UIUserInterfaceStyle.light, .dark] {
            let foreground = ContrastTests.rgb(ColorResource(name: text, bundle: .main), style)
            let ratio = foreground.contrast(with: ContrastTests.rgb(ColorResource(name: ground, bundle: .main), style))
            #expect(ratio >= 4.5, "\(text) on \(ground) in \(style == .dark ? "dark" : "light"): \(ratio)")
        }
    }

    @Test func contrastOfBlackOnWhiteIsTwentyOne() {
        #expect(abs(SRGB(hex: 0x000000).contrast(with: .white) - 21) < 0.01)
        #expect(abs(SRGB.white.contrast(with: .white) - 1) < 0.01)
    }
}
