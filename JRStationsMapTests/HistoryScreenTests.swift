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
            let traits = UITraitCollection(userInterfaceStyle: style)
            let ratio = Contrast.ratio(
                UIColor(resource: ColorResource(name: text, bundle: .main)).resolvedColor(with: traits),
                UIColor(resource: ColorResource(name: ground, bundle: .main)).resolvedColor(with: traits)
            )
            #expect(ratio >= 4.5, "\(text) on \(ground) in \(style == .dark ? "dark" : "light"): \(ratio)")
        }
    }

    @Test func contrastOfBlackOnWhiteIsTwentyOne() {
        #expect(abs(Contrast.ratio(.black, .white) - 21) < 0.01)
        #expect(abs(Contrast.ratio(.white, .white) - 1) < 0.01)
    }
}

enum Contrast {
    static func ratio(_ first: UIColor, _ second: UIColor) -> Double {
        let lighter = max(luminance(first), luminance(second))
        let darker = min(luminance(first), luminance(second))
        return (lighter + 0.05) / (darker + 0.05)
    }

    static func luminance(_ color: UIColor) -> Double {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    static func linear(_ value: CGFloat) -> Double {
        let channel = Double(value)
        return channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
    }
}
