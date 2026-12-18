import SwiftUI

enum JRLaunchRoute: Equatable {
    case home
    case designCatalog

    static let catalogArgument = "-designCatalog"

    init(arguments: [String]) {
        self = arguments.contains(JRLaunchRoute.catalogArgument) ? .designCatalog : .home
    }
}

struct JRAppRoot: View {
    let route: JRLaunchRoute

    var body: some View {
        switch route {
        case .home:
            ContentView()
        case .designCatalog:
            JRCatalogView()
        }
    }
}
