import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

struct LineLookTests {
    static let kyoto = 34.9858

    static func weight(pointsPerKilometer: Double) -> LineWeight {
        let world = 360 * TraceGeometry.metersPerDegree * cos(kyoto * .pi / 180) / 1000
        return LineWeight(scale: pointsPerKilometer * world, latitude: kyoto)
    }

    static func distance(_ color: SIMD3<Double>, _ hex: String) throws -> Double {
        let target = try #require(SRGB(hex: hex))
        let offset = color - SIMD3(target.red, target.green, target.blue)
        return max(offset.max(), -offset.min())
    }

    @Test(arguments: [(400.0, 10.0), (60, 10), (24, 8), (13, 6.5), (3, 3.5), (0.1, 3.5), (0, 3.5)])
    func linesGetThinnerAsTheMapZoomsOut(pointsPerKilometer: Double, line: Double) {
        #expect(Self.weight(pointsPerKilometer: pointsPerKilometer).line == line)
    }

    @Test func theCasingAndTheDotFollowTheLine() {
        #expect(LineWeight.close.casing.lineWidth == 15)
        #expect(LineWeight.close.dot == 23)
        #expect(LineWeight.close.hasCasing)
        let far = LineWeight(line: LineWeight.thinnest)
        #expect(!far.hasCasing)
        #expect(abs(far.dot - 13.8) < 0.001)
        #expect(far.lane == 4.5)
    }

    @Test(arguments: [
        ("1E88FF", "3AA8FF", "1457E0"),
        ("B04ADB", "C964F0", "7B2CC9"),
        ("E8452C", "FF7A3D", "D3222E"),
    ])
    func theTintsComeCloseToTheOnesInTheDesign(base: String, light: String, dark: String) throws {
        let tint = LineColor.tint(base)
        #expect(try Self.distance(tint.light, light) < 0.06)
        #expect(try Self.distance(tint.dark, dark) < 0.06)
    }

    @Test(arguments: ["FFD700", "878DDC", "000000", "FFFFFF", "808080", nil] as [String?])
    func everyLineColourGivesALighterAndADarkerEnd(hex: String?) {
        let tint = LineColor.tint(hex)
        for color in [tint.light, tint.dark] {
            #expect(color.min() >= 0 && color.max() <= 1)
        }
        #expect(tint.light.max() >= tint.dark.max())
        #expect(tint.color(0) != tint.color(1) || hex == "000000")
    }

    @Test func aHueTurnsTheShortWayAndNoFurtherThanItsTarget() {
        #expect(LineTint.turn(8, toward: [240], by: 11) == -3)
        #expect(LineTint.turn(230, toward: [240], by: 11) == 240)
        #expect(LineTint.turn(282, toward: [60, 180, 300], by: 6) == 288)
    }

    @Test func aLineIsLightAtKyotoAndDarkSixKilometresAway() throws {
        let wave = try #require(LineWave.fitting(.near))
        let kyoto = LineWave.lightest
        #expect(abs(wave.share(at: kyoto)) < 0.001)
        #expect(abs(wave.share(at: kyoto + SIMD2(6, 0)) - 1) < 0.001)
        #expect(abs(wave.share(at: kyoto + SIMD2(0, -6)) - 1) < 0.001)
        #expect(abs(wave.share(at: kyoto + SIMD2(12, 0))) < 0.001)
        #expect(LineWave.kilometers(StationMapDefaults.start.center) == kyoto)
    }

    @Test func twoPiecesOfALineMeetInTheSameColour() throws {
        let track = [
            CLLocationCoordinate2D(latitude: 34.98, longitude: 135.70),
            CLLocationCoordinate2D(latitude: 34.99, longitude: 135.80),
            CLLocationCoordinate2D(latitude: 35.06, longitude: 135.86),
        ]
        let tint = LineColor.tint("1E88FF")
        let wave = try #require(LineWave.fitting(.near))
        let first = wave.stops(along: Array(track[0...1]), tint: tint)
        let second = wave.stops(along: Array(track[1...2]), tint: tint)
        #expect(first.first?.location == 0)
        #expect(first.last?.location == 1)
        #expect(first.count > 2)
        #expect(first.last?.color == second.first?.color)
        #expect(first.map(\.location) == first.map(\.location).sorted())
        #expect(wave.stops(along: [track[0], track[0]], tint: tint).isEmpty)
        #expect(wave.stops(along: [track[0]], tint: tint).isEmpty)
        #expect(LineWave.fitting(.overview) == nil)
    }

    @Test func everyLineIsShadedAndOnlyUpClose() throws {
        let database = try StationDatabase.bundled()
        let japan = StationArea(region: StationDatabaseTests.japan)
        for detail in [LineDetail.near, .close] {
            let paths = try database.linePaths(detail, in: japan)
            #expect(paths.contains { $0.kind == .shinkansen })
            #expect(paths.allSatisfy { !$0.shades.isEmpty })
            #expect(paths.allSatisfy { ($0.color == ShinkansenSilver.color) == ($0.kind == .shinkansen) })
        }
        #expect(try database.linePaths(.overview, in: japan).allSatisfy(\.shades.isEmpty))
    }

    @MainActor
    @Test(arguments: [(626_000.0, true), (1_600_000, false), (3_000_000, false)])
    func theNameMovesAboveTheHubWhenAStationWouldCoverIt(scale: Double, isCrowded: Bool) throws {
        let model = StationMapModel.bundled()
        let kyoto = StationSample.hub(lines: 5)
        model.show(StationMapDefaults.start, scale: scale)
        #expect(model.stations.contains { $0.id == kyoto.id })
        #expect(model.crowdsLabel(of: kyoto, keeping: [kyoto.id]) == isCrowded)
        #expect(!model.crowdsLabel(of: nil, keeping: []))
        #expect(StationHub.labelBox(above: true).maxY < StationHub.labelBox(above: false).minY)
        let tag = ShinkansenTag.box(radius: Size.hub / 2).offsetBy(dx: 0, dy: -StationHub.lift)
        #expect(StationHub.labelBox(for: kyoto, above: true).maxY < tag.minY)
        #expect(StationHub.labelBox(for: StationSample.hub(lines: 1), above: true).maxY == -StationHub.top)
        let marks = model.marks(keeping: [kyoto.id], selected: kyoto)
        #expect((marks.hubSpace.raisedLabel != nil) == isCrowded)
        #expect(abs(StationHubLabel.width(of: kyoto.name) - 68) < 4)
    }

    @MainActor
    @Test func aTouchWithinReachOfTwoStationsChoosesTheNearer() throws {
        let model = StationMapModel.bundled()
        let ginza = Coordinate(latitude: 35.671, longitude: 139.761)
        let span = MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        let scale = 1_100_000.0
        model.show(MKCoordinateRegion(center: ginza.point, span: span), scale: scale)
        let both: Set = ["Q801436", "Q801655"]
        let pins = model.pins(keeping: both)
        let shimbashi = try #require(pins.first { $0.id == "Q801436" }).place
        let yurakucho = try #require(pins.first { $0.id == "Q801655" }).place
        let way = (StationDensity.position(yurakucho) - StationDensity.position(shimbashi)) * scale
        for (share, nearer) in [(0.45, "Q801436"), (0.55, "Q801655")] {
            let touch = CGPoint(x: way.x * share, y: way.y * share)
            #expect(model.station(at: touch, from: shimbashi, keeping: both)?.id == nearer)
        }
    }

    @MainActor
    @Test func farOutTheMapDrawsItsLinesInOneColorEach() async throws {
        let model = StationMapModel.bundled()
        model.show(StationDatabaseTests.japan)
        let local = model.lines.filter { $0.kind == .conventional }
        #expect(!local.isEmpty)
        #expect(local.allSatisfy { $0.shades.isEmpty })
        let settled = Box(false)
        let map = Map(initialPosition: .region(StationDatabaseTests.japan)) {
            RailLines(lines: model.lines, lit: model.express, weight: model.weight)
        }
        .onMapCameraChange(frequency: .onEnd) { _ in settled.value = true }
        let window = try Host.show(map)
        for _ in 0..<20 where !settled.value {
            try await Host.settle()
        }
        #expect(settled.value)
        window.isHidden = true
    }

    @MainActor
    @Test func aTouchChoosesTheStationNearestToIt() throws {
        let model = StationMapModel.bundled()
        let ginza = Coordinate(latitude: 35.671, longitude: 139.761)
        let span = MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        let scale = 1_750_000.0
        model.show(MKCoordinateRegion(center: ginza.point, span: span), scale: scale)
        let shimbashi = try #require(model.stations.first { $0.id == "Q801436" }).place
        let yurakucho = try #require(model.stations.first { $0.id == "Q801655" }).place
        let way = (StationDensity.position(yurakucho) - StationDensity.position(shimbashi)) * scale
        let offset = CGPoint(x: way.x, y: way.y)
        #expect(model.station(at: offset, from: shimbashi, keeping: [])?.id == "Q801655")
        #expect(model.station(at: .zero, from: shimbashi, keeping: [])?.id == "Q801436")
        #expect(model.station(at: CGPoint(x: 35, y: 15), from: yurakucho, keeping: []) == nil)
        let corner = CGPoint(x: offset.x - 20, y: offset.y - 20)
        #expect(model.station(at: corner, from: shimbashi, keeping: [])?.id == "Q801655")
        model.heading = 90
        #expect(model.station(at: CGPoint(x: way.y, y: -way.x), from: shimbashi, keeping: [])?.id == "Q801655")
        #expect(model.station(at: offset, from: shimbashi, keeping: [])?.id != "Q801655")
        let marker = StationMapMarker(
            station: StationRecord(id: "a", title: "A", latitude: 35, longitude: 135), hub: nil,
            nearest: { $1.x > 0 ? "b" : nil }, onSelect: { #expect($0 == "b") }
        )
        marker.touch(CGPoint(x: 5, y: 0))
    }

    @Test func theHubNamesTheStationWithoutTheWordStation() {
        let name = LocalizedText(japanese: "京都駅", english: "Kyōto Station")
        #expect(name.withoutStation == LocalizedText(japanese: "京都", english: "Kyōto"))
        #expect(LocalizedText(japanese: "駅", english: "Station").withoutStation.japanese == "駅")
        #expect(StationHubLabel.showsBoth(name))
        #expect(!StationHubLabel.showsBoth(StationSample.longName.detail.summary.name))
    }
}
