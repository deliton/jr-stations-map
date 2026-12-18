import SwiftUI

@main
struct JRStationsMapApp: App {
    private let showsCatalog = ProcessInfo.processInfo.arguments.contains("-playbook")

    var body: some Scene {
        WindowGroup {
            if showsCatalog {
                ComponentCatalog()
            } else {
                ContentView()
            }
        }
    }
}
