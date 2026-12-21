import Foundation

struct LaunchOptions: Equatable, Sendable {
    static let playbookFlag = "-playbook"
    static let routeFlag = "-route"
    static let skipSplashFlag = "-skipSplash"

    let showsPlaybook: Bool
    let skipsSplash: Bool
    let route: Route?

    init(arguments: [String]) {
        showsPlaybook = arguments.contains(Self.playbookFlag)
        skipsSplash = arguments.contains(Self.skipSplashFlag)
        let index = arguments.firstIndex(of: Self.routeFlag).map { $0 + 1 }
        route = index.flatMap { arguments.indices.contains($0) ? Route(path: arguments[$0]) : nil }
    }
}
