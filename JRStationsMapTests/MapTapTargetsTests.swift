import CoreGraphics
import Testing

@testable import JRStationsMap

struct MapTapTargetsTests {
    static let targets = MapTapTargets(
        stations: [
            MapTapSpot(id: "kyoto", point: CGPoint(x: 100, y: 100)),
            MapTapSpot(id: "tofukuji", point: CGPoint(x: 130, y: 100)),
        ],
        pins: [MapTapSpot(id: "temple", point: CGPoint(x: 100, y: 86))]
    )

    @Test(arguments: [
        (CGPoint(x: 100, y: 100), MapTapTarget.station("kyoto")),
        (CGPoint(x: 100, y: 90), .station("kyoto")),
        (CGPoint(x: 100, y: 84), .station("kyoto")),
        (CGPoint(x: 100, y: 80), .place("temple")),
        (CGPoint(x: 80, y: 45), .place("temple")),
        (CGPoint(x: 114, y: 104), .station("kyoto")),
        (CGPoint(x: 117, y: 104), .station("tofukuji")),
        (CGPoint(x: 130, y: 121), .station("tofukuji")),
    ])
    func aTapChoosesTheDotOrWhatIsCloser(tap: CGPoint, target: MapTapTarget) {
        #expect(Self.targets.target(at: tap) == target)
    }

    @Test(arguments: [CGPoint(x: 100, y: 30), CGPoint(x: 160, y: 100), CGPoint(x: 100, y: 124)])
    func aTapOnTheEmptyMapChoosesNothing(tap: CGPoint) {
        #expect(Self.targets.target(at: tap) == nil)
    }
}
