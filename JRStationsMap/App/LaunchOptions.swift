import Foundation

struct LaunchOptions: Equatable, Sendable {
    static let playbookFlag = "-playbook"
    static let routeFlag = "-route"
    static let skipSplashFlag = "-skipSplash"
    static let splashSecondsFlag = "-splashSeconds"
    static let drawnPhotosFlag = "-drawnPhotos"

    let showsPlaybook: Bool
    let drawsPhotos: Bool
    let splashHold: Duration
    let route: Route?

    init(arguments: [String]) {
        showsPlaybook = arguments.contains(Self.playbookFlag)
        drawsPhotos = arguments.contains(Self.drawnPhotosFlag)
        let seconds = Self.value(after: Self.splashSecondsFlag, in: arguments).flatMap(Double.init)
        if arguments.contains(Self.skipSplashFlag) {
            splashHold = .zero
        } else {
            splashHold = seconds.map { .milliseconds(Int($0 * 1000)) } ?? Motion.splashHold
        }
        route = Self.value(after: Self.routeFlag, in: arguments).flatMap(Route.init(path:))
    }

    static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }
}
