import SwiftUI
import Testing

@testable import JRStationsMap

final class ValueBox<Value>: @unchecked Sendable {
    var value: Value

    init(_ value: Value) {
        self.value = value
    }

    var binding: Binding<Value> {
        Binding(get: { self.value }, set: { self.value = $0 })
    }
}

@MainActor
struct DesignInteractionTests {
    @Test func selectingASegmentUpdatesTheBinding() {
        let box = ValueBox(JRCatalogFilter.all)
        let select = JRSelection.select(JRCatalogFilter.food, in: box.binding)
        #expect(box.value == .all)
        select()
        #expect(box.value == .food)
    }

    @Test func layerToggleFlipsItsBinding() {
        let box = ValueBox(false)
        let toggle = JRSelection.toggle(box.binding)
        toggle()
        #expect(box.value)
        toggle()
        #expect(!box.value)
    }

    @Test func clearButtonEmptiesTheSearchText() {
        let box = ValueBox("Kyo")
        JRSearchField.clearAction(for: box.binding)()
        #expect(box.value.isEmpty)
    }

    @Test func highlightSplitsAroundTheFirstCaseInsensitiveMatch() {
        let highlight = JRHighlight("Kyoto Tower", matching: " kyo ")
        #expect(highlight.prefix.isEmpty)
        #expect(highlight.match == "Kyo")
        #expect(highlight.suffix == "to Tower")
        let middle = JRHighlight("Tō-ji", matching: "o")
        #expect(middle.prefix == "T")
        #expect(middle.match == "ō")
        #expect(middle.prefix + middle.match + middle.suffix == "Tō-ji")
    }

    @Test(arguments: ["", "   ", "Nara"])
    func highlightKeepsTheWholeTitleWhenNothingMatches(query: String) {
        let highlight = JRHighlight("Kyoto", matching: query)
        #expect(highlight.prefix == "Kyoto")
        #expect(highlight.match.isEmpty)
        #expect(highlight.suffix.isEmpty)
    }

    @Test func resultsCountUsesSingularForOne() {
        #expect(JRResultsCount.text(for: 1) == "1 result")
        #expect(JRResultsCount.text(for: 0) == "0 results")
        #expect(JRResultsCount.text(for: 12) == "12 results")
    }

    @Test func skeletonShimmerStaysVisible() {
        let samples = stride(from: 0.0, through: 1.0, by: 0.05).map(JRSkeletonRow.shimmerOpacity(at:))
        #expect(samples.allSatisfy { $0 >= 0.55 && $0 <= 1 })
        #expect(JRSkeletonRow.shimmerOpacity(at: 0.5) == 1)
    }

    @Test func interchangeRingClosesOnTheFirstLineColour() {
        let colors = JRInterchangeMarker.colors(for: [.kyoto, .nara])
        #expect(colors == [JRRailLine.kyoto.tint.color, JRRailLine.nara.tint.color, JRRailLine.kyoto.tint.color])
        #expect(JRInterchangeMarker.colors(for: []) == [JRPalette.surface.color])
    }

    @Test func catalogGridFillsTheLastRow() {
        #expect(JRCatalogGrid<JRIcon, EmptyView>.padding(for: 7, start: 6, columns: 3) == 2)
        #expect(JRCatalogGrid<JRIcon, EmptyView>.padding(for: 6, start: 3, columns: 3) == 0)
    }

    @Test func catalogNoActionDoesNothing() {
        JRCatalog.none()
        #expect(JRCatalogTypography.detail(for: .badge) == "Inter-SemiBold · 12 pt · tracking 0")
        #expect(JRCatalogMetrics.motionSummary == "Pulse 2.4 s · shimmer 1.2 s · spin 0.8 s")
    }

    @Test(arguments: [
        ([String](), JRLaunchRoute.home),
        (["JRStationsMap"], JRLaunchRoute.home),
        (["JRStationsMap", "-designCatalog"], JRLaunchRoute.designCatalog),
    ])
    func launchArgumentsPickTheRootScreen(arguments: [String], route: JRLaunchRoute) {
        #expect(JRLaunchRoute(arguments: arguments) == route)
    }

    @Test func pauseMotionArgumentFreezesAnimations() {
        #expect(JRLaunchRoute.pausesMotion(in: ["JRStationsMap", "-designCatalog", "-pauseMotion"]))
        #expect(!JRLaunchRoute.pausesMotion(in: ["JRStationsMap", "-designCatalog"]))
    }

    @Test func componentsFallBackToTheDesignDefaults() {
        let style = JRButtonStyle()
        #expect(style.variant == .primary)
        #expect(style.size == .regular)
        #expect(style.isFullWidth)
        #expect(JRIconView(icon: .train).size == JRIconSize.medium)
        #expect(JRIconTile(icon: .train).foreground == JRPalette.ink)
        #expect(JRCategoryIcon(category: .temple).diameter == JRSize.stationDot)
        let result = JRSearchResult(title: "Nara", japanese: "奈良", icon: .train, tint: JRPalette.ink)
        #expect(result.meta.isEmpty)
        #expect(JRSearchResultRow(result: result, action: JRCatalog.none).query.isEmpty)
    }
}
