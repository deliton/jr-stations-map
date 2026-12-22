import Testing

@testable import JRStationsMap

struct RouteTests {
    @Test(arguments: [
        ("station/Q801046", Route.station("Q801046")),
        ("nearby/Q801046", Route.nearby("Q801046")),
        ("place/Q1", Route.place("Q1")),
        ("line/Q1157044-jr-west", Route.line("Q1157044-jr-west")),
        ("credits", Route.credits),
    ])
    func pathsRoundTrip(path: String, route: Route) {
        #expect(Route(path: path) == route)
        #expect(route.path == path)
    }

    @Test(arguments: ["", "station", "station/", "town/Q1", "/Q1", "credits/Q1", "credit"])
    func unknownPathsAreNoRoute(path: String) {
        #expect(Route(path: path) == nil)
    }

    @Test func launchArgumentsPickTheScreenAndOptions() {
        let options = LaunchOptions(arguments: ["app", "-skipSplash", "-route", "station/Q801046"])
        #expect(options.route == .station("Q801046"))
        #expect(options.splashHold == .zero)
        #expect(LaunchOptions(arguments: ["-splashSeconds", "2.5"]).splashHold == .milliseconds(2500))
        #expect(LaunchOptions(arguments: ["-splashSeconds", "x"]).splashHold == Motion.splashHold)
        #expect(!options.showsPlaybook)
        #expect(LaunchOptions(arguments: ["-playbook"]).showsPlaybook)
        #expect(LaunchOptions(arguments: ["-route"]).route == nil)
        #expect(LaunchOptions(arguments: []) == LaunchOptions(arguments: ["-other"]))
    }
}

@MainActor
struct RouterTests {
    @Test func openingPushesOnceAndClosesSearch() {
        let router = Router()
        router.search()
        #expect(router.isSearching)
        router.open(.station("a"))
        router.open(.station("a"))
        #expect(router.path == [.station("a")])
        #expect(!router.isSearching)
        router.open(.line("b"))
        router.back()
        #expect(router.path == [.station("a")])
    }

    @Test func homeClearsEverything() {
        let router = Router(path: [.place("p"), .station("s")])
        router.search()
        router.closeSearch()
        #expect(!router.isSearching)
        router.search()
        router.home()
        #expect(router.path.isEmpty)
        #expect(!router.isSearching)
        router.back()
        #expect(router.path.isEmpty)
    }
}
