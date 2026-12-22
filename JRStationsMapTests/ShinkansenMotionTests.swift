import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

struct SampleMap {
    var center = CGPoint(x: 878_000, y: 397_000)
    var pointsPerUnit = 10.0
    var angle = 0.0

    var toWorld: CGAffineTransform {
        CGAffineTransform(translationX: -196, y: -400)
            .concatenating(CGAffineTransform(rotationAngle: angle))
            .concatenating(CGAffineTransform(scaleX: 1 / pointsPerUnit, y: 1 / pointsPerUnit))
            .concatenating(CGAffineTransform(translationX: center.x, y: center.y))
    }

    func place(_ point: CGPoint) -> Coordinate {
        let spot = point.applying(toWorld)
        let latitude = atan(sinh((0.5 - Double(spot.y) / MapFrame.world) * 2 * .pi)) * 180 / .pi
        return Coordinate(latitude: latitude, longitude: (Double(spot.x) / MapFrame.world - 0.5) * 360)
    }

    var frame: MapFrame? {
        MapFrame(around: CGPoint(x: 196, y: 400)) { place($0) }
    }
}

@MainActor
struct ShinkansenMotionTests {
    static func line(_ id: String, _ map: SampleMap, from start: CGPoint, to end: CGPoint) -> ExpressPath {
        ExpressPath(id: id, lineID: id, coordinates: [start, end].map { map.place($0).point })
    }

    static func isClose(_ first: CGPoint, _ second: CGPoint) -> Bool {
        ShinkansenRoute.distance(first, second) < 0.01
    }

    @Test(arguments: [0.0, 0.7, .pi])
    func theFramePutsAPlaceWhereTheMapShowsIt(angle: Double) throws {
        let map = SampleMap(angle: angle)
        let frame = try #require(map.frame)
        for point in [CGPoint(x: 10, y: 20), CGPoint(x: 380, y: 790)] {
            #expect(Self.isClose(frame.point(map.place(point)), point))
        }
        #expect(abs(frame.scale / (map.pointsPerUnit * MapFrame.world) - 1) < 0.001)
    }

    @Test func aMapThatCannotSayWhereItIsHasNoFrame() {
        #expect(MapFrame(around: .zero) { _ in nil } == nil)
        #expect(MapFrame(around: .zero) { _ in Coordinate(latitude: 35, longitude: 135) } == nil)
    }

    @Test func aShortDragMovesTheLightAndALongOneDrawsItAgain() throws {
        let map = SampleMap()
        let motion = ShinkansenMotion()
        let lines = [Self.line("a", map, from: CGPoint(x: -500, y: 300), to: CGPoint(x: 900, y: 420))]
        motion.show(lines, detail: .near, in: map.frame)
        let drawn = motion.scene
        #expect(drawn.routes.count == 1)
        #expect(motion.drift.isIdentity)

        let near = SampleMap(center: CGPoint(x: 878_002, y: 397_000))
        motion.follow(lines, in: near.frame)
        #expect(motion.scene == drawn)
        #expect(Self.isClose(CGPoint.zero.applying(motion.drift), CGPoint(x: -20, y: 0)))

        let far = SampleMap(center: CGPoint(x: 878_020, y: 397_000))
        motion.follow(lines, in: far.frame)
        #expect(motion.drift.isIdentity)
        #expect(motion.scene.routes[0][0].x < drawn.routes[0][0].x - 190)
    }

    @Test func aPinchDrawsTheLightAgainAtItsOwnWidth() {
        let map = SampleMap()
        let motion = ShinkansenMotion()
        let lines = [Self.line("a", map, from: CGPoint(x: 0, y: 300), to: CGPoint(x: 390, y: 420))]
        motion.show(lines, detail: .near, in: map.frame)
        motion.follow(lines, in: SampleMap(pointsPerUnit: 10.5).frame)
        #expect(!motion.drift.isIdentity)
        motion.follow(lines, in: SampleMap(pointsPerUnit: 14).frame)
        #expect(motion.drift.isIdentity)
        #expect(ShinkansenRoute.length(motion.scene.routes[0]) > 540)
    }

    @Test func aMapWithoutTheShinkansenHasNothingToDraw() {
        let map = SampleMap()
        let motion = ShinkansenMotion()
        let line = Self.line("a", map, from: CGPoint(x: 0, y: 300), to: CGPoint(x: 390, y: 420))
        var asked = 0
        let place = {
            asked += 1
            return map.frame
        }
        motion.show([], detail: .near, in: place())
        motion.follow([], in: place())
        #expect(motion.scene == ShinkansenScene())
        #expect(!motion.isRunning)
        #expect(asked == 0)
        motion.follow([line], in: place())
        #expect(motion.scene.routes.count == 1)
        #expect(motion.isRunning)
        #expect(asked == 1)
        motion.show([line], detail: .overview, in: map.frame)
        #expect(!motion.scene.isClose)
        motion.follow([line], in: nil)
        #expect(motion.scene.routes.isEmpty)
        motion.show([line], detail: .near, in: map.frame)
        motion.follow([], in: map.frame)
        #expect(motion.scene.routes.isEmpty)
    }

    @Test func onlyMarksOnTheLineAreCutOutOfTheLight() {
        let map = SampleMap()
        let motion = ShinkansenMotion()
        let line = Self.line("a", map, from: CGPoint(x: 0, y: 300), to: CGPoint(x: 390, y: 300))
        motion.show([line], detail: .near, in: map.frame)
        let covers = [CGPoint(x: 100, y: 305), CGPoint(x: 100, y: 600)].map {
            MapCover.circle(map.place($0), radius: 10)
        }
        motion.cover(covers)
        #expect(motion.scene.holes.count == 1)
        #expect(abs((motion.scene.holes.first?.box.midY ?? 0) - 305) < 0.01)
        motion.cover([])
        #expect(motion.scene.holes.isEmpty)
    }

    @Test func aNewSizeDrawsTheLinesAcrossIt() {
        let map = SampleMap()
        let motion = ShinkansenMotion()
        motion.show(
            [Self.line("a", map, from: CGPoint(x: 0, y: 1000), to: CGPoint(x: 390, y: 1000))], detail: .near,
            in: map.frame)
        #expect(motion.scene.routes.isEmpty)
        motion.fit(CGRect(x: 0, y: 0, width: 393, height: 1100))
        #expect(motion.scene.routes.count == 1)
        #expect(motion.middle == CGPoint(x: 196.5, y: 550))
    }
}

@MainActor
@Suite(.serialized)
struct ShinkansenViewTests {
    static let route = [CGPoint(x: 0, y: 100), CGPoint(x: 390, y: 60)]
    static let hole = ShinkansenHole(box: CGRect(x: 100, y: 60, width: 60, height: 60), corner: 40)

    static func canvas(
        _ routes: [[CGPoint]], holes: [ShinkansenHole] = [], isClose: Bool = true, pace: ShinkansenPace = .running
    ) -> ShinkansenCanvas {
        let area = CGRect(x: 0, y: 0, width: 393, height: 800)
        return ShinkansenCanvas(
            scene: ShinkansenScene(routes: routes, holes: holes, area: area, isClose: isClose),
            origin: CGPoint(x: 0, y: 40), pace: pace, isDark: true
        )
    }

    static func moving(_ lines: [CAShapeLayer]) -> Int {
        lines.filter { $0.animation(forKey: ShinkansenStrand.key) != nil }.count
    }

    @Test func theLinesMoveOnlyWhileTheyAreOnAWindow() throws {
        let view = ShinkansenMotionView()
        view.show(Self.canvas([Self.route]))
        let strand = try #require(view.strands.first)
        #expect(Self.moving(strand.wind + strand.light) == 0)

        let window = try Host.show(Color.clear)
        window.addSubview(view)
        #expect(Self.moving(strand.wind) == 3)
        #expect(Self.moving(strand.light) == strand.light.count)
        view.removeFromSuperview()
        #expect(Self.moving(strand.wind + strand.light) == 0)
        window.isHidden = true
    }

    @Test func reduceMotionStopsTheWindAndHidesTheLight() throws {
        let window = try Host.show(Color.clear)
        let view = ShinkansenMotionView()
        window.addSubview(view)
        view.show(Self.canvas([Self.route]))
        view.show(Self.canvas([Self.route], pace: .still))
        let strand = try #require(view.strands.first)
        #expect(Self.moving(strand.wind + strand.light) == 0)
        #expect(strand.wind.allSatisfy { !$0.isHidden })
        #expect(strand.light.allSatisfy { $0.isHidden })
        window.isHidden = true
    }

    @Test func farOutOnlyTheCoreOfTheLightRuns() throws {
        let window = try Host.show(Color.clear)
        let view = ShinkansenMotionView()
        window.addSubview(view)
        view.show(Self.canvas([Self.route], isClose: false))
        let strand = try #require(view.strands.first)
        #expect(strand.wind.allSatisfy { $0.isHidden })
        #expect(Self.moving(strand.light) == 4)
        window.isHidden = true
    }

    @Test func layersComeAndGoWithTheRoutes() {
        let view = ShinkansenMotionView()
        view.show(Self.canvas([Self.route, Self.route], holes: [Self.hole]))
        #expect(view.strands.count == 2)
        #expect(view.layer.sublayers?.first?.mask != nil)
        view.show(Self.canvas([Self.route]))
        #expect(view.strands.count == 1)
        #expect(view.layer.sublayers?.first?.mask == nil)
        #expect(view.layer.sublayers?.first?.position == CGPoint(x: 0, y: -40))
        view.show(Self.canvas([]))
        #expect(view.strands.isEmpty)
    }

    @Test func theScreenFollowsTheMapWithoutWaitingForSwiftUI() throws {
        let map = SampleMap()
        let motion = ShinkansenMotion()
        let view = ShinkansenMotionView()
        motion.attach(view)
        view.show(ShinkansenCanvas(motion: motion, pace: .running, isDark: true))
        motion.widen(to: 4)
        let line = ShinkansenMotionTests.line("a", map, from: CGPoint(x: 0, y: 300), to: CGPoint(x: 390, y: 300))
        motion.show([line], detail: .near, in: map.frame)
        let stage = try #require(view.layer.sublayers?.first)
        #expect(view.strands.count == 1)
        #expect(stage.mask == nil)
        #expect(view.rails.contains { ($0.path?.boundingBox.width ?? 0) > 300 })
        #expect(view.rails.allSatisfy { $0.lineWidth == 4 })
        motion.cover([MapCover.circle(map.place(CGPoint(x: 100, y: 300)), radius: 10)])
        #expect(stage.mask != nil)
        motion.follow([line], in: SampleMap(center: CGPoint(x: 878_002, y: 397_000)).frame)
        #expect(abs(stage.affineTransform().tx + 20) < 0.01)
        motion.widen(to: 3)
        motion.follow([line], in: map.frame)
        #expect(view.rails.allSatisfy { $0.lineWidth == 3 })
        motion.follow([], in: map.frame)
        #expect(view.strands.isEmpty)
        #expect(view.rails.allSatisfy { $0.path?.isEmpty == true })
        #expect(stage.mask == nil)
        #expect(stage.affineTransform().isIdentity)
    }

    @Test func overlappingMarksStayCutOut() {
        let twin = ShinkansenHole(box: Self.hole.box.offsetBy(dx: 20, dy: 0), corner: 10)
        let holes = ShinkansenMotionView.union([Self.hole, twin])
        #expect(holes.contains(CGPoint(x: 140, y: 90), using: .evenOdd))
        #expect(holes.contains(CGPoint(x: 105, y: 90), using: .evenOdd))
        #expect(!holes.contains(CGPoint(x: 220, y: 90), using: .evenOdd))
    }

    @Test func theRingsPulseOnAWindowAndRestWithReduceMotion() throws {
        let window = try Host.show(Color.clear)
        let view = ShinkansenPulseView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        view.show(isMoving: true, isDark: true)
        #expect(view.rings.allSatisfy { $0.animation(forKey: ShinkansenPulseView.key) == nil })
        window.addSubview(view)
        view.layoutIfNeeded()
        #expect(view.rings.allSatisfy { $0.animation(forKey: ShinkansenPulseView.key) != nil })
        view.show(isMoving: false, isDark: false)
        #expect(view.rings.allSatisfy { $0.animation(forKey: ShinkansenPulseView.key) == nil })
        #expect(view.rings.map(\.opacity) == [0.55, 0.3])
        #expect(view.rings.map { ($0.transform.m11 * 100).rounded() } == [135, 170])
        window.isHidden = true
    }

    @Test func aPulsingRingGrowsAndFadesOnTheScreen() async throws {
        let window = try Host.show(Color.clear)
        let view = ShinkansenPulseView(frame: CGRect(x: 100, y: 100, width: 60, height: 60))
        view.show(isMoving: true, isDark: true)
        window.addSubview(view)
        view.layoutIfNeeded()
        try await Host.settle()
        let ring = try #require(view.rings.first)
        let shown = try #require(ring.presentation())
        #expect(shown.opacity != ring.opacity)
        #expect(shown.transform.m11 != ring.transform.m11)
        window.isHidden = true
    }

    @Test func theLayerShowsTheMotionOnTheScreen() async throws {
        let map = SampleMap()
        let motion = ShinkansenMotion()
        let window = try Host.show(ShinkansenMotionLayer(motion: motion).ignoresSafeArea())
        try await Host.settle()
        #expect(motion.middle == CGPoint(x: 196.5, y: 426))
        motion.show(
            [ShinkansenMotionTests.line("a", map, from: CGPoint(x: 0, y: 300), to: CGPoint(x: 390, y: 420))],
            detail: .near, in: map.frame)
        try await Host.settle()
        let view = try #require(Self.views(ShinkansenMotionView.self, in: window).first)
        #expect(view.strands.count == 1)
        window.isHidden = true
    }

    @Test func everyStopPulsesEvenWhereItsTagDoesNotFit() async throws {
        var stop = StationRecord(id: "a", title: "A", latitude: 35, longitude: 135)
        let local = StationRecord(id: "b", title: "B", latitude: 35, longitude: 135)
        stop.isShinkansenStop = true
        let window = try Host.show(
            VStack {
                StationMapMarker(station: stop, hub: nil) { _ in }
                StationMapMarker(station: stop, hub: nil, tag: .right) { _ in }
                StationMapMarker(station: local, hub: nil) { _ in }
            }
        )
        try await Host.settle()
        #expect(Self.views(ShinkansenPulseView.self, in: window).count == 2)
        window.isHidden = true
    }

    static func views<Kind: UIView>(_ kind: Kind.Type, in view: UIView) -> [Kind] {
        [view as? Kind].compactMap { $0 } + view.subviews.flatMap { views(kind, in: $0) }
    }
}
