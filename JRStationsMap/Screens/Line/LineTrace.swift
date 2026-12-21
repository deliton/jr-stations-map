import MapKit
import SwiftUI

struct TraceProjection {
    let west: Double
    let east: Double
    let south: Double
    let north: Double
    let widthScale: Double

    init?(_ points: [Coordinate]) {
        guard let first = points.first else { return nil }
        west = points.map(\.longitude).reduce(first.longitude, min)
        east = points.map(\.longitude).reduce(first.longitude, max)
        south = points.map(\.latitude).reduce(first.latitude, min)
        north = points.map(\.latitude).reduce(first.latitude, max)
        widthScale = cos((south + north) / 2 * .pi / 180)
    }

    var spanX: Double { max((east - west) * widthScale, 1e-6) }
    var spanY: Double { max(north - south, 1e-6) }

    func point(_ coordinate: Coordinate, in size: CGSize, inset: CGFloat) -> CGPoint {
        let width = Double(size.width - inset * 2)
        let height = Double(size.height - inset * 2)
        let scale = min(width / spanX, height / spanY)
        let centerX = Double(size.width) / 2
        let centerY = Double(size.height) / 2
        return CGPoint(
            x: centerX + (coordinate.longitude - (west + east) / 2) * widthScale * scale,
            y: centerY - (coordinate.latitude - (south + north) / 2) * scale
        )
    }
}

struct LineTrace: Equatable {
    let paths: [[Coordinate]]
    let stations: [Coordinate]
    let ends: [Coordinate]
    let usesShape: Bool

    init(profile: LineProfile) {
        let decoded = profile.shape.map { piece in
            EncodedPolyline.decode(piece).map { Coordinate(latitude: $0.latitude, longitude: $0.longitude) }
        }
        .filter { $0.count > 1 }
        usesShape = !decoded.isEmpty
        paths = usesShape ? decoded : Self.fallback(profile)
        stations = profile.stops.map(\.station.coordinate)
        let main = LineLayout.groups(of: profile).first?.stops ?? []
        ends = [main.first, main.last].compactMap { $0?.station.coordinate }
    }

    static func fallback(_ profile: LineProfile) -> [[Coordinate]] {
        let groups = LineLayout.groups(of: profile)
        let all = profile.stops.map(\.station)
        return groups.map { group in
            let junction = all.first { $0.id == group.id }.map { [$0.coordinate] } ?? []
            return junction + group.stops.map(\.station.coordinate)
        }
        .filter { $0.count > 1 }
    }

    var projection: TraceProjection? {
        TraceProjection(paths.flatMap { $0 } + stations)
    }
}

struct LineTraceView: View {
    static let inset: CGFloat = 18
    let trace: LineTrace
    let projection: TraceProjection
    let color: Color
    let name: String

    var body: some View {
        Canvas { context, size in
            let place: (Coordinate) -> CGPoint = { projection.point($0, in: size, inset: Self.inset) }
            for path in trace.paths {
                let line = Path { $0.addLines(path.map(place)) }
                context.stroke(line, with: .color(Color(.lineCasing)), style: Self.stroke(9))
                context.stroke(line, with: .color(color), style: Self.stroke(5))
            }
            for station in trace.stations {
                context.fill(Self.dot(at: place(station), radius: 3.5), with: .color(Color(.surface)))
            }
            for end in trace.ends {
                let dot = Self.dot(at: place(end), radius: 6)
                context.fill(dot, with: .color(Color(.surface)))
                context.stroke(dot, with: .color(color), lineWidth: 3)
            }
        }
        .frame(height: 190)
        .background(Color(.mapBg), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        .accessibilityElement()
        .accessibilityLabel(Text("\(name)の路線図"))
        .accessibilityIdentifier("line.trace")
    }

    static func stroke(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }

    static func dot(at point: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
    }
}
