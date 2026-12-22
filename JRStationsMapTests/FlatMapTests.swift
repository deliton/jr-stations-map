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

    static func compare(_ flat: FlatMap, with drawn: (Coordinate) -> CGPoint?, _ detail: String) throws {
        let middle = try #require(drawn(kyoto))
        for place in [north, east] {
            let shown = apart(middle, try #require(drawn(place)))
            let computed = apart(flat.place(kyoto), flat.place(place))
            #expect(hypot(shown.dx, shown.dy) > 40)
            #expect(
                hypot(shown.dx - computed.dx, shown.dy - computed.dy) < 3, "\(shown) and \(computed), \(detail)"
            )
        }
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
        let size = map.bounds.inset(by: map.safeAreaInsets).size
        let flat = try #require(FlatMap(camera, size: size))
        try Self.compare(
            flat, with: { map.convert($0.point, toPointTo: map) }, "rect \(camera.rect.size), size \(size)"
        )
        window.isHidden = true
    }

    @Test(arguments: [0.0, 40.0])
    func placesAreAsFarApartAsTheHomeMapDrawsThem(heading: Double) async throws {
        let seen = Box<(camera: SettledCamera, proxy: MapProxy)?>(nil)
        let size = Box(CGSize.zero)
        let start = MapCamera(centerCoordinate: Self.kyoto.point, distance: 10_000, heading: heading)
        let map = MapReader { proxy in
            Map(initialPosition: .camera(start))
                .onMapCameraChange(frequency: .onEnd) { seen.value = (SettledCamera($0), proxy) }
                .onGeometryChange(for: CGSize.self) {
                    $0.size
                } action: {
                    size.value = $0
                }
        }
        let window = try Host.show(map.safeAreaInset(edge: .bottom) { Color.clear.frame(height: 200) })
        for _ in 0..<20 where seen.value == nil {
            try await Host.settle()
        }
        try await Host.settle()
        let (camera, proxy) = try #require(seen.value)
        #expect(abs(camera.heading - heading) < 1)
        let flat = try #require(FlatMap(camera, size: size.value))
        try Self.compare(
            flat, with: { proxy.convert($0.point, to: .global) }, "rect \(camera.rect.size), size \(size.value)"
        )
        window.isHidden = true
    }
}
