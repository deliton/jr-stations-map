import Prefire
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct ComponentCatalogTests {
    @Test func everyPreviewInThePlaybookRenders() throws {
        let models = PreviewModels.models
        #expect(models.count > 40)
        for model in models {
            let renderer = ImageRenderer(content: model.content())
            let image = try #require(renderer.uiImage, "\(model.name) did not render")
            #expect(image.size.width > 0)
        }
    }

    @Test func catalogRendersAtIPhoneSize() throws {
        let size = CGSize(width: 393, height: 852)
        let renderer = ImageRenderer(content: ComponentCatalog().frame(width: size.width, height: size.height))
        let image = try #require(renderer.uiImage)
        #expect(image.size == size)
    }
}
