import CoreGraphics

struct MapCover: Equatable {
    let place: Coordinate
    let box: CGRect
    let corner: CGFloat

    static func circle(_ place: Coordinate, radius: CGFloat, lift: CGFloat = 0) -> MapCover {
        let box = CGRect(x: -radius, y: -radius - lift, width: 2 * radius, height: 2 * radius)
        return MapCover(place: place, box: box, corner: radius)
    }

    func placed(_ project: (Coordinate) -> CGPoint?) -> CGRect? {
        project(place).map { box.offsetBy(dx: $0.x, dy: $0.y) }
    }
}

struct ShinkansenHole: Equatable {
    let box: CGRect
    let corner: CGFloat
}

struct ShinkansenScene: Equatable {
    var routes: [[CGPoint]] = []
    var holes: [ShinkansenHole] = []
    var area = CGRect.zero
    var isClose = true
    var bands: [[[CGPoint]]] = []
    var width: CGFloat = 0
}

@MainActor
final class ShinkansenMotion {
    static let margin: CGFloat = 90
    static let stretch: CGFloat = 1.2
    static let reach: CGFloat = 20
    static let patience = 50
    static let pause: Duration = .milliseconds(100)

    private(set) var scene = ShinkansenScene()
    private(set) var drift = CGAffineTransform.identity
    private weak var screen: ShinkansenMotionView?
    private var area = CGRect(origin: .zero, size: StationMapDefaults.size)
    private var tracks: [ShinkansenPiece] = []
    private var trackIDs: [String] = []
    private var detail = LineDetail.near
    private var width: CGFloat = 0
    private var covers: [MapCover] = []
    private var frame: MapFrame?

    var middle: CGPoint {
        CGPoint(x: area.midX, y: area.midY)
    }

    func fit(_ area: CGRect) {
        guard area != self.area, !area.isEmpty else { return }
        self.area = area
        draw()
    }

    var isRunning: Bool { !tracks.isEmpty }

    func widen(to width: CGFloat) {
        self.width = width
    }

    func attach(_ screen: ShinkansenMotionView) {
        self.screen = screen
    }

    func show(_ lines: [ExpressPath], detail: LineDetail, in frame: @autoclosure () -> MapFrame?) {
        load(lines)
        self.detail = detail
        self.frame = isRunning ? frame() : nil
        draw()
    }

    func follow(_ lines: [ExpressPath], in place: @autoclosure () -> MapFrame?) {
        let isNew = load(lines)
        guard isRunning else {
            clear()
            return
        }
        let frame = place()
        guard let frame, let drawn = self.frame, !isNew else {
            self.frame = frame
            draw()
            return
        }
        let drift = drawn.drift(to: frame)
        if width != scene.width || Self.isWorn(drift, around: middle) {
            self.frame = frame
            draw()
        } else if drift != self.drift {
            self.drift = drift
            screen?.refresh()
        }
    }

    func catchUp(every pause: Duration = ShinkansenMotion.pause, in place: () -> MapFrame?) async {
        for _ in 0..<Self.patience where isRunning && frame == nil {
            frame = place()
            draw()
            guard frame == nil else { return }
            try? await Task.sleep(for: pause)
        }
    }

    func cover(_ covers: [MapCover]) {
        guard covers != self.covers else { return }
        self.covers = covers
        let next = holes(near: scene.routes)
        if next != scene.holes {
            scene.holes = next
            screen?.refresh()
        }
    }

    static func isWorn(_ drift: CGAffineTransform, around middle: CGPoint) -> Bool {
        let size = abs(drift.a * drift.d - drift.b * drift.c).squareRoot()
        let moved = middle.applying(drift)
        return size > stretch || size < 1 / stretch || ShinkansenRoute.distance(middle, moved) > margin
    }

    @discardableResult
    private func load(_ lines: [ExpressPath]) -> Bool {
        let names = lines.map(\.id)
        guard names != trackIDs else { return false }
        trackIDs = names
        tracks = lines.map { path in
            ShinkansenPiece(lineID: path.lineID, points: path.coordinates.map { MapFrame.spot(Coordinate($0)) })
        }
        return true
    }

    private func draw() {
        guard let frame, !tracks.isEmpty else {
            clear()
            return
        }
        let seen = area.insetBy(dx: -Self.margin, dy: -Self.margin)
        let routes = ShinkansenRoute.routes(pieces(in: seen, frame), in: seen)
        present(
            ShinkansenScene(
                routes: routes, holes: holes(near: routes), area: area, isClose: detail != .overview,
                bands: bands(routes, frame), width: width
            )
        )
    }

    private func bands(_ routes: [[CGPoint]], _ frame: MapFrame) -> [[[CGPoint]]] {
        guard let wave = LineWave.fitting(detail) else {
            return ShinkansenRail.bands(routes) { _ in ShinkansenSilver.turn }
        }
        return ShinkansenRail.bands(routes) { point in
            let place = MapFrame.place(point.applying(frame.toWorld))
            return 1 - wave.share(at: LineWave.kilometers(place.point))
        }
    }

    private func pieces(in seen: CGRect, _ frame: MapFrame) -> [ShinkansenPiece] {
        let around = seen.applying(frame.toWorld)
        return tracks.flatMap { track in
            ShinkansenRoute.visible(track.points, in: around).map { stretch in
                ShinkansenPiece(lineID: track.lineID, points: stretch.map { $0.applying(frame.toScreen) })
            }
        }
    }

    private func clear() {
        guard !scene.routes.isEmpty else { return }
        present(ShinkansenScene())
    }

    private func present(_ next: ShinkansenScene) {
        guard next != scene || !drift.isIdentity else { return }
        scene = next
        drift = .identity
        screen?.refresh()
    }

    private func holes(near routes: [[CGPoint]]) -> [ShinkansenHole] {
        guard let frame, !routes.isEmpty else { return [] }
        return covers.compactMap { cover in
            let point = frame.point(cover.place)
            let box = cover.box.offsetBy(dx: point.x, dy: point.y)
            let middle = CGPoint(x: box.midX, y: box.midY)
            let reach = hypot(box.width, box.height) / 2 + Self.reach
            let isNear = routes.contains { ShinkansenRoute.passes($0, within: reach, of: middle) }
            return isNear ? ShinkansenHole(box: box, corner: cover.corner) : nil
        }
    }
}
