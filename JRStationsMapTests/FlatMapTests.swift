import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct FlatMapTests {
    static let kyoto = Coordinate(latitude: 34.9858, longitude: 135.7588)
    static let north = Coordinate(latitude: 34.9958, longitude: 135.7588)
    static let east = Coordinate(latitude: 34.9858, longitude: 135.7708)
    static let screen = CGSize(width: 393, height: 852)

    static func camera(across: Double = 40_000, heading: Double = 0) -> SettledCamera {
        let middle = MKMapPoint(kyoto.point)
        let rect = MKMapRect(x: middle.x - across / 2, y: middle.y - across, width: across, height: across * 2)
        return SettledCamera(region: MKCoordinateRegion(rect), rect: rect, heading: heading)
    }

    static func apart(_ first: CGPoint, _ second: CGPoint) -> CGVector {
        CGVector(dx: second.x - first.x, dy: second.y - first.y)
    }

    @Test func theCentreIsTheOriginAndNorthIsUp() throws {
        let flat = try #require(FlatMap(Self.camera(), size: Self.screen))
        let middle = flat.place(Self.kyoto)
        #expect(abs(middle.x) < 0.01 && abs(middle.y) < 0.01)
        #expect(flat.place(Self.north).y < -10)
        #expect(flat.place(Self.east).x > 10)
    }

    @Test func aMapTurnedToTheEastHasEastUp() throws {
        let flat = try #require(FlatMap(Self.camera(heading: 90), size: Self.screen))
        let east = flat.place(Self.east)
        #expect(east.y < -10)
        #expect(abs(east.x) < 0.01)
    }

    @Test func aMapWithoutASizeHasNoPlaces() {
        #expect(FlatMap(Self.camera(), size: .zero) == nil)
        #expect(FlatMap(Self.camera(across: 0), size: Self.screen) == nil)
    }

    @Test(arguments: [0.0, 40.0])
    func placesAreAsFarApartAsMapKitDrawsThem(heading: Double) async throws {
        let window = try Host.show(Color.clear)
        let map = MKMapView(frame: CGRect(origin: .zero, size: Self.screen))
        window.addSubview(map)
        map.camera = MKMapCamera(
            lookingAtCenter: Self.kyoto.point, fromDistance: 10_000, pitch: 0, heading: heading
        )
        try await Host.settle()
        let camera = SettledCamera(region: map.region, rect: map.visibleMapRect, heading: map.camera.heading)
        #expect(abs(camera.heading - heading) < 1)
        let flat = try #require(FlatMap(camera, size: Self.screen))
        for place in [Self.north, Self.east] {
            let drawn = Self.apart(
                map.convert(Self.kyoto.point, toPointTo: map), map.convert(place.point, toPointTo: map)
            )
            let computed = Self.apart(flat.place(Self.kyoto), flat.place(place))
            #expect(hypot(drawn.dx, drawn.dy) > 40)
            #expect(hypot(drawn.dx - computed.dx, drawn.dy - computed.dy) < 3, "\(drawn) and \(computed)")
        }
        window.isHidden = true
    }
}
