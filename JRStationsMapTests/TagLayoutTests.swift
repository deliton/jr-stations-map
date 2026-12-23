import CoreGraphics
import Testing

@testable import JRStationsMap

@MainActor
struct TagLayoutTests {
    nonisolated static let museum = "京都国立博物館"
    nonisolated static let crowds: [([CGPoint], TagSide?)] = [
        ([], .right),
        ([CGPoint(x: 40, y: -10)], .left),
        ([CGPoint(x: -40, y: -10)], .right),
        ([CGPoint(x: 40, y: -40)], .right),
        ([CGPoint(x: 40, y: -10), CGPoint(x: -40, y: -10)], nil),
    ]
    nonisolated static let neighbours: [(Double, TagSide?)] = [(40, nil), (85, .right)]

    static func place(_ point: CGPoint) -> Coordinate {
        Coordinate(latitude: -point.y / 1000, longitude: point.x / 1000)
    }

    static func stop(_ id: String, at point: CGPoint = .zero) -> StationRecord {
        let place = place(point)
        return StationRecord(id: id, title: id, latitude: place.latitude, longitude: place.longitude)
    }

    static func sides(
        _ stops: [StationRecord], hub: String? = nil, heading: Double = 0, pins: [CGPoint] = []
    ) -> [String: TagSide] {
        TagLayout(scale: 360_000, heading: heading, hubID: hub, dot: 12, places: pins.map(place)).sides(of: stops)
    }

    @Test(arguments: crowds)
    func aTagLeavesItsSideToAPlace(pins: [CGPoint], side: TagSide?) {
        #expect(Self.sides([Self.stop("a")], pins: pins)["a"] == side)
    }

    @Test(arguments: [(CGPoint(x: 40, y: -40), TagSide.left), (CGPoint(x: 40, y: 0), .right)])
    func theSelectedStationHoldsItsTagHigher(pin: CGPoint, side: TagSide) {
        #expect(Self.sides([Self.stop("a")], hub: "a", pins: [pin]) == ["a": side])
    }

    @Test(arguments: [(CGPoint(x: 40, y: -10), TagSide.right), (CGPoint(x: -40, y: 10), .left)])
    func aTurnedMapMovesThePlacesAround(pin: CGPoint, side: TagSide) {
        #expect(Self.sides([Self.stop("a")], heading: 180, pins: [pin]) == ["a": side])
    }

    @Test func eastIsUpWhenTheMapFacesEast() {
        let layout = TagLayout(scale: 360_000, heading: 90, hubID: nil, dot: 12, places: [])
        let middle = layout.spot(Self.place(.zero))
        let east = layout.spot(Self.place(CGPoint(x: 10, y: 0)))
        #expect(abs(east.x - middle.x) < 0.01)
        #expect(abs(east.y - middle.y + 10) < 0.01)
    }

    @Test(arguments: neighbours)
    func twoTagsNeverOverlap(apart: Double, second: TagSide?) {
        let sides = Self.sides([Self.stop("a"), Self.stop("b", at: CGPoint(x: apart, y: 0))])
        #expect(sides["a"] == .right)
        #expect(sides["b"] == second)
    }

    @Test(arguments: [0.14, 0.07, 0.056, 0.045])
    func theSightsAroundKyotoKeepTheirPinsAndNoTagCoversThem(span: Double) async throws {
        let area = MapPlacesTests.area(span: span)
        let project = MapPlacesTests.projection(area)
        let kyoto = SelectedStation(StationSample.kyoto)
        let map = StationMapModel.bundled()
        map.show(StationMapTests.region(span: span))
        let places = MapPlacesModel(store: try StationLibrary.bundled())
        places.showsHistory = false
        await places.load(area)
        let space = map.marks(keeping: [kyoto.id], selected: kyoto).hubSpace
        places.arrange(around: [], hub: kyoto.coordinate, space: space, project: project)
        #expect(!places.pins.isEmpty)
        let showsMuseum = places.pins.contains { $0.name.japanese == Self.museum }
        #expect(showsMuseum == (span < 0.06))
        let marks = map.marks(keeping: [kyoto.id], selected: kyoto, places: places.pins)
        #expect(marks.tagged[kyoto.id] != nil)
        for tag in marks.tags.compactMap({ $0.placed(project) }) {
            for pin in places.pins.compactMap({ project($0.coordinate) }) {
                #expect(!tag.insetBy(dx: 1, dy: 1).intersects(MapMarks.pinHead.offsetBy(pin)))
            }
        }
    }
}
