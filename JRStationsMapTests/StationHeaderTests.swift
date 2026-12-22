import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct StationHeaderTests {
    @Test func theLinkNamesTheStationsPointForAnyMapsApp() {
        let link = MapsLink(Coordinate(latitude: 34.9858, longitude: 135.7588), name: "京都駅")
        #expect(link.defaultApp?.absoluteString == "geo-navigation:///place?coordinate=34.9858,135.7588")
        #expect(
            link.appleMaps?.absoluteString
                == "https://maps.apple.com/?ll=34.9858,135.7588&q=%E4%BA%AC%E9%83%BD%E9%A7%85"
        )
    }

    @Test(arguments: [(true, ["geo-navigation"]), (false, ["geo-navigation", "https"])])
    func appleMapsOpensOnlyWhenNoAppTakesThePlace(accepted: Bool, schemes: [String]) async throws {
        let opened = Box<[String]>([])
        let action = OpenURLAction { url in
            opened.value.append(url.scheme ?? "")
            return accepted ? .handled : .discarded
        }
        MapsLink(StationSample.kyotoSummary.coordinate, name: "京都駅").opening(with: action)()
        try await Host.settle()
        #expect(opened.value == schemes)
    }

    @Test(arguments: [Segment.overview.id, Segment.history.id, Segment.explore.id])
    func theClockTurnsLightOnlyOverTheHistoryHeader(section: String) async throws {
        let store = try StationLibrary.bundled()
        let content = try #require(try await StationContent.load(id: StationScreenTests.kyoto, from: store))
        let window = try Host.show(
            StationOverview(content: content, isAnimated: false, section: section).screenChrome().environment(Router())
        )
        try await Host.settle()
        let covers = window.windowScene?.windows.filter { $0.rootViewController is LightStatusBarController } ?? []
        #expect(covers.contains { !$0.isHidden } == (section == Segment.history.id))
        window.rootViewController = nil
        window.isHidden = true
    }

    @Test func theExploreTabCreditsTheLineShapesItDraws() async throws {
        let store = try StationLibrary.bundled()
        let content = try #require(try await StationContent.load(id: StationScreenTests.kyoto, from: store))
        #expect(!content.tracks.isEmpty)
        #expect(content.credits(for: Segment.explore.id).lineShapes)
        #expect(!content.credits(for: Segment.history.id).lineShapes)
        #expect(content.credits(for: Segment.history.id).photos.isEmpty)
        #expect(!StationSample.content.credits(for: Segment.explore.id).lineShapes)
    }
}
