import SwiftUI

@main
struct JRStationsMapApp: App {
    init() {
        JRFontFace.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            JRAppRoot(route: JRLaunchRoute(arguments: ProcessInfo.processInfo.arguments))
        }
    }
}
