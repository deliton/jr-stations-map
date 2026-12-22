import MapKit
import Observation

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
}

@MainActor
@Observable
final class ShinkansenMotion {
    static let margin: CGFloat = 60
    static let stretch: CGFloat = 1.12
    static let reach: CGFloat = 20

    private(set) var scene = ShinkansenScene()
    private(set) var drift = CGAffineTransform.identity
    @ObservationIgnored private var area = CGRect(origin: .zero, size: StationMapDefaults.size)
    @ObservationIgnored private var tracks: [ShinkansenPiece] = []
    @ObservationIgnored private var trackIDs: [String] = []
    @ObservationIgnored private var isClose = true
    @ObservationIgnored private var covers: [MapCover] = []
    @ObservationIgnored private var frame: MapFrame?

    var middle: CGPoint {
        CGPoint(x: area.midX, y: area.midY)
    }

    func fit(_ area: CGRect) {
        guard area != self.area, !area.isEmpty else { return }
        self.area = area
        draw()
    }

    func show(_ lines: [LinePath], detail: LineDetail, in frame: MapFrame?) {
        load(lines)
        isClose = detail != .overview
        self.frame = frame
        draw()
    }

    func follow(_ lines: [LinePath], in frame: MapFrame?) {
        let isNew = load(lines)
        guard !tracks.isEmpty || !scene.routes.isEmpty else { return }
        guard let frame, let drawn = self.frame, !isNew else {
            self.frame = frame
            draw()
            return
        }
        let drift = drawn.drift(to: frame)
        if Self.isWorn(drift, around: middle) {
            self.frame = frame
            draw()
        } else if drift != self.drift {
            self.drift = drift
        }
    }

    func cover(_ covers: [MapCover]) {
        guard covers != self.covers else { return }
        self.covers = covers
        let next = holes(near: scene.routes)
        if next != scene.holes {
            scene.holes = next
        }
    }

    static func isWorn(_ drift: CGAffineTransform, around middle: CGPoint) -> Bool {
        let size = abs(drift.a * drift.d - drift.b * drift.c).squareRoot()
        let moved = middle.applying(drift)
        return size > stretch || size < 1 / stretch || ShinkansenRoute.distance(middle, moved) > margin
    }

    @discardableResult
    private func load(_ lines: [LinePath]) -> Bool {
        let express = lines.filter { $0.kind == .shinkansen }
        let names = express.map(\.id)
        guard names != trackIDs else { return false }
        trackIDs = names
        tracks = express.map { path in
            ShinkansenPiece(lineID: path.lineID, points: path.coordinates.map { MapFrame.spot(Coordinate($0)) })
        }
        return true
    }

    private func draw() {
        guard let frame, !tracks.isEmpty else {
            clear()
            return
        }
        let pieces = tracks.map { track in
            ShinkansenPiece(lineID: track.lineID, points: track.points.map { $0.applying(frame.toScreen) })
        }
        let routes = ShinkansenRoute.routes(pieces, in: area.insetBy(dx: -Self.margin, dy: -Self.margin))
        let next = ShinkansenScene(routes: routes, holes: holes(near: routes), area: area, isClose: isClose)
        if next != scene {
            scene = next
        }
        if !drift.isIdentity {
            drift = .identity
        }
    }

    private func clear() {
        guard !scene.routes.isEmpty else { return }
        scene = ShinkansenScene()
        drift = .identity
    }

    private func holes(near routes: [[CGPoint]]) -> [ShinkansenHole] {
        guard let frame, !routes.isEmpty else { return [] }
        return covers.compactMap { cover in
            let point = frame.point(cover.place)
            let box = cover.box.offsetBy(dx: point.x, dy: point.y)
            let middle = CGPoint(x: box.midX, y: box.midY)
            let reach = hypot(box.width, box.height) / 2 + Self.reach
            let isNear = routes.contains { ShinkansenRoute.distance(from: middle, to: $0) < reach }
            return isNear ? ShinkansenHole(box: box, corner: cover.corner) : nil
        }
    }
}
