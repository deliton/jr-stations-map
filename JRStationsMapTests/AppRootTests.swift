import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct AppRootTests {
    @Test(arguments: [[String](), ["-playbook"]])
    func rootRendersForLaunchArguments(arguments: [String]) throws {
        let size = CGSize(width: 393, height: 852)
        let root = AppRoot(arguments: arguments).frame(width: size.width, height: size.height)
        let image = try #require(ImageRenderer(content: root).uiImage)
        #expect(image.size == size)
    }
}
