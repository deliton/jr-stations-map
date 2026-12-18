import SwiftUI

enum JRLaunchRoute: Equatable {
    case home
    case designCatalog

    static let catalogArgument = "-designCatalog"
    static let pauseMotionArgument = "-pauseMotion"

    init(arguments: [String]) {
        self = arguments.contains(JRLaunchRoute.catalogArgument) ? .designCatalog : .home
    }

    static func pausesMotion(in arguments: [String]) -> Bool {
        arguments.contains(pauseMotionArgument)
    }
}

struct JRAppRoot: View {
    let route: JRLaunchRoute
    var pausesMotion = false

    var body: some View {
        Group {
            switch route {
            case .home:
                ContentView()
            case .designCatalog:
                JRCatalogView()
            }
        }
        .environment(\.jrPausesMotion, pausesMotion)
    }
}
