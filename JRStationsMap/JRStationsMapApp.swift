import SwiftUI

@main
struct JRStationsMapApp: App {
    init() {
        JRFontFace.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            let arguments = ProcessInfo.processInfo.arguments
            JRAppRoot(
                route: JRLaunchRoute(arguments: arguments),
                pausesMotion: JRLaunchRoute.pausesMotion(in: arguments)
            )
        }
    }
}
