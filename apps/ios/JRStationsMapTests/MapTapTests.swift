import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct MapTapTests {
    static let yurakucho = "Q801655"

    static func model(scale: Double = 1_750_000) -> StationMapModel {
        let model = StationMapModel.bundled()
        let span = MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        let center = LocationFixtures.yurakucho.coordinate.point
        model.show(MKCoordinateRegion(center: center, span: span), scale: scale)
        return model
    }

    static func map(
        _ model: StationMapModel, fix: UserFix?, showsStations: Bool = true, chosen: Box<[String]>
    ) -> StationMapView {
        StationMapView(
            model: model, locator: MapLocator(), fix: fix, selected: nil, showsStations: showsStations,
            places: MapPlacePins(places: [], selectedID: nil) { _ in },
            onSelect: { chosen.value.append($0) }, onSettle: { _ in }, onMove: {}, motion: ShinkansenMotion()
        )
    }

    @Test func aTapOnThePositionDotSelectsTheStationUnderIt() throws {
        let model = Self.model()
        let station = try #require(model.stations.first { $0.id == Self.yurakucho })
        let fix = UserFix(coordinate: station.place, accuracyMeters: 10)
        let chosen = Box<[String]>([])
        Self.map(model, fix: fix, showsStations: false, chosen: chosen).selectStation(underPositionAt: .zero)
        Self.map(model, fix: nil, chosen: chosen).selectStation(underPositionAt: .zero)
        #expect(chosen.value.isEmpty)
        let map = Self.map(model, fix: fix, chosen: chosen)
        map.selectStation(underPositionAt: CGPoint(x: 0, y: 5000))
        #expect(chosen.value.isEmpty)
        map.selectStation(underPositionAt: .zero)
        #expect(chosen.value == [Self.yurakucho])
        #expect(map.nearest(to: station, at: CGPoint(x: 2, y: 2)) == Self.yurakucho)
        #expect(map.nearest(to: station, at: CGPoint(x: 0, y: 5000)) == nil)
    }

    @Test func aTapIsMeasuredFromTheMiddleOfWhatWasTouched() {
        let touched = Box<[CGPoint]>([])
        let dot = UserMapContent(fix: nil) { touched.value.append($0) }
        dot.tap(CGPoint(x: Size.icon / 2 + 3, y: Size.icon / 2))
        let station = StationRecord(id: "a", title: "A", latitude: 35, longitude: 135)
        let nearest: (StationRecord, CGPoint) -> String? = { _, offset in
            touched.value.append(offset)
            return "b"
        }
        let chosen = Box<[String]>([])
        let choose: (String) -> Void = { chosen.value.append($0) }
        StationMapMarker(station: station, hub: nil, nearest: nearest, onSelect: choose)
            .tap(CGPoint(x: Size.hit / 2, y: Size.hit / 2 - 4))
        StationMapMarker(station: station, hub: StationSample.hub(lines: 1), nearest: nearest, onSelect: choose)
            .tap(CGPoint(x: Size.hub / 2, y: StationHub.height / 2))
        StationMapMarker(station: station, hub: nil, onSelect: choose).tap(.zero)
        #expect(touched.value == [CGPoint(x: 3, y: 0), CGPoint(x: 0, y: -4), .zero])
        #expect(chosen.value == ["b", "b", "a"])
    }

    @Test(arguments: [(38.0, true), (58, true), (90, false), (-20, false)])
    func theNameLeavesThePositionDotFree(south: Double, isAbove: Bool) throws {
        let scale = 3_000_000.0
        let model = Self.model(scale: scale)
        let station = try #require(model.stations.first { $0.id == Self.yurakucho })
        let name = StationSample.kyoto.summary.name.withoutStation
        let hub = SelectedStation(id: station.id, name: name, coordinate: station.place, lines: [])
        let latitude = station.place.latitude - south * 360 * cos(station.place.latitude * .pi / 180) / scale
        let user = Coordinate(latitude: latitude, longitude: station.place.longitude)
        #expect(!model.crowdsLabel(of: hub, keeping: []))
        #expect(model.crowdsLabel(of: hub, keeping: [], user: user) == isAbove)
        #expect(model.marks(keeping: [], selected: hub, user: user).labelIsAbove == isAbove)
        #expect(UserFix(coordinate: user, accuracyMeters: 10).spot == user)
        #expect(LocationFixtures.approximate.spot == nil)
    }

    @Test func aMapWithItsStationsHiddenHasNoMarks() async throws {
        let model = StationMapModel.bundled()
        let window = try Host.show(Self.map(model, fix: nil, showsStations: false, chosen: Box([])))
        for _ in 0..<40 where model.status == .loading {
            try await Host.settle()
        }
        #expect(!model.stations.isEmpty)
        #expect(ShinkansenViewTests.views(ShinkansenPulseView.self, in: window).isEmpty)
        window.isHidden = true
    }

    @Test func aSelectedPlaceHasItsCalloutOverTheMap() async throws {
        let model = MapPlacesModel(store: try StationLibrary.bundled())
        await model.load(MapPlacesTests.close)
        model.arrange(around: [], project: MapPlacesTests.projection(MapPlacesTests.close))
        let layer = MapCalloutLayer(places: model) { _ in }.frame(width: 393, height: 852)
        let window = try Host.show(layer)
        let bare = try await Self.picture(of: window)
        let pin = try #require(model.pins.first)
        model.toggle(pin.id) { _ in CGPoint(x: 196, y: 400) }
        let shown = try await Self.picture(of: window)
        #expect(shown != bare)
        model.follow { _ in CGPoint(x: 196, y: -400) }
        let past = try await Self.picture(of: window)
        #expect(past == bare)
        model.follow { _ in CGPoint(x: 196, y: 100) }
        let below = try await Self.picture(of: window)
        #expect(below != bare)
        #expect(below != shown)
        window.isHidden = true
    }

    @Test func aPlacePinIsDrawnOnceWhileTheMapMoves() async throws {
        let place = MapPlaceSample.toji
        let start = MapCamera(centerCoordinate: place.coordinate.point, distance: 3000)
        let map = Map(initialPosition: .camera(start)) {
            MapPlacePins(places: [place], selectedID: nil) { _ in }
        }
        let window = try Host.show(map)
        for _ in 0..<20 where Self.annotations(in: window).isEmpty {
            try await Host.settle()
        }
        let layers = Self.annotations(in: window).map(\.layer)
        #expect(layers.map(\.shouldRasterize) == [true])
        #expect(layers.map(\.rasterizationScale) == [window.traitCollection.displayScale])
        window.isHidden = true
    }

    static func annotations(in view: UIView) -> [MKAnnotationView] {
        let own = (view as? MKAnnotationView).map { [$0] } ?? []
        return own + view.subviews.flatMap { annotations(in: $0) }
    }

    static func picture(of window: UIWindow) async throws -> Data {
        try await Host.settle()
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        return try #require(image.pngData())
    }

    @Test func theMovingViewsAreOnlyMadeInCode() {
        #expect(ShinkansenMotionView(coder: NSCoder()) == nil)
        #expect(ShinkansenPulseView(coder: NSCoder()) == nil)
        #expect(PulseRing(coder: NSCoder()) == nil)
    }
}
