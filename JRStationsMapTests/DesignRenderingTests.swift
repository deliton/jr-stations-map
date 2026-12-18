import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct DesignRenderingTests {
    static let width: CGFloat = 393

    static func render(_ view: some View) throws -> UIImage {
        let renderer = ImageRenderer(content: view.frame(width: width).background(JRPalette.canvas.color))
        renderer.proposedSize = ProposedViewSize(width: width, height: nil)
        return try #require(renderer.uiImage)
    }

    @Test func colourSectionRenders() throws {
        let image = try Self.render(JRCatalogColors())
        #expect(image.size.width == Self.width)
        #expect(image.size.height > 1_000)
    }

    @Test func typographySectionRenders() throws {
        #expect(try Self.render(JRCatalogTypography()).size.height > 1_000)
    }

    @Test func metricsAndIconSectionsRender() throws {
        #expect(try Self.render(JRCatalogMetrics()).size.height > 800)
        #expect(try Self.render(JRCatalogIcons()).size.height > 400)
    }

    @Test func controlsSectionRenders() throws {
        #expect(try Self.render(JRCatalogControls()).size.height > 600)
    }

    @Test func contentSectionRenders() throws {
        #expect(try Self.render(JRCatalogContent()).size.height > 1_000)
    }

    @Test func searchAndTimelineSectionsRender() throws {
        #expect(try Self.render(JRCatalogSearch()).size.height > 600)
        #expect(try Self.render(JRCatalogTimeline()).size.height > 400)
    }

    @Test func mapSectionRenders() throws {
        #expect(try Self.render(JRCatalogMap()).size.height > 500)
    }

    @Test func filterBarFallsBackToTheGridIconWithoutAnIcon() throws {
        let bar = JRFilterBar(selection: .constant(1), segments: [JRSegment(value: 1, title: "All")])
        let image = try #require(ImageRenderer(content: bar.frame(width: 120)).uiImage)
        #expect(image.size.height >= JRSize.filterSegment)
    }

    @Test(arguments: [JRLaunchRoute.home, JRLaunchRoute.designCatalog])
    func appRootRendersEveryRoute(route: JRLaunchRoute) throws {
        let renderer = ImageRenderer(content: JRAppRoot(route: route).frame(width: Self.width, height: 852))
        let image = try #require(renderer.uiImage)
        #expect(image.size == CGSize(width: Self.width, height: 852))
    }

    @Test func pinsAndButtonsRenderAtTheirDesignSizes() throws {
        #expect(try Self.render(JRPlacePin(category: .temple)).size.width == Self.width)
        let pin = ImageRenderer(content: JRPlacePin(category: .food, size: .small)).uiImage
        #expect(pin?.size.width == JRSize.pinSmall)
        let station = ImageRenderer(content: JRStationDot(line: .kyoto)).uiImage
        #expect(station?.size == CGSize(width: JRSize.stationDot, height: JRSize.stationDot))
        let hub = ImageRenderer(content: JRInterchangeMarker(lines: [.kyoto, .nara])).uiImage
        #expect(hub?.size.width == JRSize.interchange)
        let button = ImageRenderer(
            content: JRButton(title: "Go", size: .large, action: JRCatalog.none).frame(width: 200))
        #expect(button.uiImage?.size.height == JRSize.largeButton)
    }
}
