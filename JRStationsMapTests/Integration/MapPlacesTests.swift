import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapPlacesTests {
    static let toji = "Q1046403"
    static let tower = "Q1201304"
    static let close = area(span: 0.05)
    static let wide = area(span: 0.14)

    static func area(latitude: Double = 34.9858, longitude: Double = 135.7588, span: Double) -> StationArea {
        StationArea(
            region: MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
            )
        )
    }

    static func projection(_ area: StationArea, width: Double = 393) -> MapPlacesModel.Projection {
        let scale = width / (area.east - area.west)
        return { place in
            CGPoint(x: (place.longitude - area.west) * scale, y: (area.north - place.latitude) * scale * 1.22)
        }
    }

    static func stations(in area: StationArea) throws -> [Coordinate] {
        try StationDatabase.bundled().stations(in: area, limit: StationMapDefaults.limit).stations
            .map { Coordinate($0.coordinate) }
    }

    static func shown(_ area: StationArea) async throws -> MapPlacesModel {
        let model = MapPlacesModel(store: try StationLibrary.bundled())
        await model.show(area, around: try stations(in: area), project: projection(area))
        return model
    }

    @Test func eachLayerListsItsOwnCategoriesWithLandmarksFirst() async throws {
        let library = try StationLibrary.bundled()
        let history = try await library.mapPlaces(.history, in: Self.wide, limit: 120)
        let sights = try await library.mapPlaces(.sights, in: Self.wide, limit: 120)
        #expect(history.allSatisfy { $0.kind.layer == .history })
        #expect(sights.allSatisfy { $0.kind.layer == .sights })
        #expect(sights.contains { $0.id == Self.tower })
        let toji = try #require(history.first { $0.id == Self.toji })
        #expect(toji.isLandmark)
        #expect(toji.walkMinutes == 16)
        let landmarks = history.map(\.isLandmark)
        #expect(landmarks == landmarks.sorted { $0 && !$1 })
        #expect(try await library.mapPlaces(.history, in: Self.wide, limit: 3) == Array(history.prefix(3)))
    }

    @Test func everyCategoryInTheDataBelongsToTheLayerItsPinShows() throws {
        for category in ["temple", "shrine", "castle", "garden", "museum", "food", "view"] {
            let isSight = PlaceKind.sightCategories.contains(category)
            #expect(PlaceKind(category).layer == (isSight ? .sights : .history))
        }
    }

    @Test(arguments: [0.05, 0.14, 0.4])
    func pinsLeaveEveryStationInViewAtEveryZoom(span: Double) async throws {
        let area = Self.area(span: span)
        let project = Self.projection(area)
        let model = try await Self.shown(area)
        let boxes = model.pins.compactMap { project($0.coordinate) }.map(MapPinLayout.box)
        #expect(boxes.count == model.pins.count)
        for station in try Self.stations(in: area).compactMap(project) {
            #expect(!boxes.contains { $0.contains(station) })
        }
        #expect(model.pins.count <= MapPinLayout.limit)
    }

    @Test func zoomingInShowsMorePlacesFromBothLayers() async throws {
        let near = try await Self.shown(Self.close)
        #expect(near.pins.contains { $0.kind.layer == .history })
        #expect(near.pins.contains { $0.kind.layer == .sights })
        #expect(near.pins.count > 5)
    }

    @Test func aLayerTurnedOffTakesItsPinsAndCalloutAway() async throws {
        let model = try await Self.shown(Self.close)
        let project = Self.projection(Self.close)
        let pin = try #require(model.pins.first { $0.kind.layer == .history })
        model.toggle(pin.id, project: project)
        #expect(model.selected == pin)
        #expect(model.calloutTip == project(pin.coordinate))
        model.showsHistory = false
        #expect(model.layers == [.sights])
        model.arrange(around: [], project: project)
        #expect(model.selected == nil)
        #expect(model.calloutTip == nil)
        #expect(!model.pins.isEmpty)
        #expect(model.pins.allSatisfy { $0.kind.layer == .sights })
        model.showsSights = false
        model.arrange(around: [], project: project)
        #expect(model.pins.isEmpty)
    }

    @Test func theChosenPlaceStaysWhileItIsOnTheMap() async throws {
        let model = try await Self.shown(Self.close)
        let pin = try #require(model.pins.last)
        model.toggle(pin.id, project: Self.projection(Self.close))
        let moved = Self.area(latitude: 34.9860, span: 0.05)
        await model.show(moved, around: [], project: Self.projection(moved))
        #expect(model.pins.first == pin)
        #expect(model.selected == pin)
        let away = Self.area(latitude: 35.68, longitude: 139.76, span: 0.05)
        await model.show(away, around: [], project: Self.projection(away))
        #expect(model.selected == nil)
        #expect(!model.pins.isEmpty)
    }

    @Test func tappingAPinAgainClosesItsCallout() async throws {
        let model = try await Self.shown(Self.close)
        let project = Self.projection(Self.close)
        let pin = try #require(model.pins.first)
        model.toggle(pin.id, project: project)
        model.toggle(pin.id, project: project)
        #expect(model.selected == nil)
        #expect(model.calloutTip == nil)
        model.follow(project)
        #expect(model.calloutTip == nil)
        model.toggle("missing", project: project)
        #expect(model.selected == nil)
    }

    @Test func aPlaceAStationAndTheAreaAreNeverChosenTogether() async throws {
        let picker = MapSelectionModel(store: try StationLibrary.bundled())
        let project = Self.projection(Self.close)
        await picker.places.show(Self.close, around: [], project: project)
        let pin = try #require(picker.places.pins.first)
        picker.showsArea = true
        picker.togglePlace(pin.id, project: project)
        #expect(!picker.showsArea)
        #expect(picker.places.selected == pin)
        picker.select("Q801046")
        #expect(picker.places.selected == nil)
        picker.togglePlace(pin.id, project: project)
        picker.toggleArea()
        #expect(picker.places.selected == nil)
        #expect(picker.showsArea)
    }

    @Test func aTapOnTheMapChoosesTheStationOrThePlaceUnderIt() async throws {
        let picker = MapSelectionModel(store: try StationLibrary.bundled())
        let map = StationMapModel.bundled()
        map.show(StationMapDefaults.start)
        let project = Self.projection(Self.wide)
        await picker.places.show(Self.wide, around: try Self.stations(in: Self.wide), project: project)
        let home = MapHomeView(map: map, store: nil, picker: picker) { _ in }
        let pin = try #require(picker.places.pins.first)
        let tip = try #require(project(pin.coordinate))
        let onPin = home.target(at: CGPoint(x: tip.x, y: tip.y - 23), project: project)
        #expect(onPin == .place(pin.id))
        home.choose(onPin, project: project)
        #expect(picker.places.selected == pin)
        home.choose(nil, project: project)
        #expect(picker.places.selected == pin)
        let kyoto = try #require(map.stations.first { $0.id == "Q801046" })
        let dot = try #require(project(Coordinate(kyoto.coordinate)))
        let onStation = home.target(at: dot, project: project)
        #expect(onStation == .station("Q801046"))
        home.choose(onStation, project: project)
        #expect(picker.places.selected == nil)
        #expect(home.target(at: CGPoint(x: -100, y: -100), project: project) == nil)
    }

    @Test func withoutAnAreaOrDataThereAreNoPins() async throws {
        let model = try await Self.shown(Self.close)
        await model.show(nil, around: [], project: Self.projection(Self.close))
        #expect(model.pins.isEmpty)
        let failing = MapPlacesModel(store: nil)
        await failing.show(Self.close, around: [], project: Self.projection(Self.close))
        failing.attach(FailingStore())
        failing.attach(nil)
        await failing.show(Self.close, around: [], project: Self.projection(Self.close))
        #expect(failing.pins.isEmpty)
    }

    @Test(arguments: [
        (MapStatus.empty, true), (.stations(3), true), (.tooMany(301), false), (.missing, false),
        (.loading, false), (.unreadable, false),
    ])
    func placesShowAtTheSameZoomAsStations(status: MapStatus, shows: Bool) {
        #expect(status.showsPlaces == shows)
    }

    @Test func theHomeMapLoadsPinsAndOpensAPlace() async throws {
        let picker = MapSelectionModel(store: try StationLibrary.bundled())
        let places = picker.places
        let opened = Box<[Route]>([])
        let home = MapHomeView(map: StationMapModel.bundled(), store: nil, picker: picker) { opened.value.append($0) }
        home.openPlace(Self.toji)
        home.openStation("Q801046")
        #expect(opened.value == [.place(Self.toji), .station("Q801046")])
        let window = try Host.show(home)
        for _ in 0..<40 where places.pins.isEmpty {
            try await Host.settle()
        }
        let pin = try #require(places.pins.first)
        places.toggle(pin.id) { _ in CGPoint(x: 196, y: 400) }
        try await Host.settle()
        places.showsHistory = false
        places.showsSights = false
        try await Host.settle()
        #expect(places.pins.isEmpty)
        window.isHidden = true
    }

    @Test func pinAndCalloutButtonsPassThePlace() throws {
        let spot = try #require(CalloutSpot(tip: CGPoint(x: 180, y: 300), in: CGSize(width: 360, height: 500)))
        var opened: [String] = []
        MapPlaceButton(place: MapPlaceSample.toji, isSelected: true) { opened.append($0) }.select()
        MapPlaceCallout(place: MapPlaceSample.tower, spot: spot) { opened.append($0) }.open()
        #expect(opened == [Self.toji, Self.tower])
    }
}
