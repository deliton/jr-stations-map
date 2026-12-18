import SwiftUI

@main
struct JRStationsMapApp: App {
    var body: some Scene {
        WindowGroup {
            AppRoot(arguments: ProcessInfo.processInfo.arguments)
        }
    }
}
