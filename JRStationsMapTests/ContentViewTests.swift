import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct ContentViewTests {
    @Test func homeScreenRendersAtIPhoneSize() throws {
        let size = CGSize(width: 393, height: 852)
        let renderer = ImageRenderer(content: ContentView().frame(width: size.width, height: size.height))
        let image = try #require(renderer.uiImage)
        #expect(image.size == size)
    }
}
