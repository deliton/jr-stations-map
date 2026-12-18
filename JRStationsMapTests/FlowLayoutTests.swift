import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct FlowLayoutTests {
    private func chips() -> some View {
        FlowLayout(spacing: 8) {
            Color.red.frame(width: 40, height: 10)
            Color.blue.frame(width: 40, height: 10)
        }
    }

    @Test func keepsItemsOnOneRowWithoutAWidthLimit() throws {
        let image = try #require(ImageRenderer(content: chips()).uiImage)
        #expect(image.size == CGSize(width: 88, height: 10))
    }

    @Test func wrapsItemsThatDoNotFit() throws {
        let image = try #require(ImageRenderer(content: chips().frame(width: 60)).uiImage)
        #expect(image.size == CGSize(width: 60, height: 28))
    }

    @Test func takesNoSpaceWhenEmpty() throws {
        let content = HStack(spacing: 0) {
            FlowLayout(spacing: 8) {}
            Color.red.frame(width: 10, height: 10)
        }
        let image = try #require(ImageRenderer(content: content).uiImage)
        #expect(image.size == CGSize(width: 10, height: 10))
    }
}
