import SwiftUI

struct AppRoot: View {
    let arguments: [String]

    var body: some View {
        if arguments.contains("-playbook") {
            ComponentCatalog()
        } else {
            ContentView()
        }
    }
}
