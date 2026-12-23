import MapKit
import SwiftUI

struct LineTint: Equatable {
    struct Tone: Equatable {
        var hue: Double
        var saturation: Double
        var value: Double
    }

    static let brightHues = [60.0, 180, 300]
    static let darkHue = [240.0]

    let light: SIMD3<Double>
    let dark: SIMD3<Double>

    init(_ base: SRGB) {
        let tone = Self.tone(of: SIMD3(base.red, base.green, base.blue))
        light = Self.channels(
            Tone(
                hue: Self.turn(tone.hue, toward: Self.brightHues, by: 6),
                saturation: tone.saturation * 0.88,
                value: min(1, tone.value + 0.09)
            )
        )
        dark = Self.channels(
            Tone(
                hue: Self.turn(tone.hue, toward: Self.darkHue, by: 11),
                saturation: min(1, tone.saturation * 1.07),
                value: tone.value * 0.89
            )
        )
    }

    func color(_ share: Double) -> Color {
        let mixed = light + (dark - light) * share
        return Color(red: mixed.x, green: mixed.y, blue: mixed.z)
    }

    static func tone(of color: SIMD3<Double>) -> Tone {
        let value = color.max()
        let spread = value - color.min()
        guard spread > 0 else { return Tone(hue: 0, saturation: 0, value: value) }
        let sixth: Double
        if color.x == value {
            sixth = (color.y - color.z) / spread
        } else if color.y == value {
            sixth = 2 + (color.z - color.x) / spread
        } else {
            sixth = 4 + (color.x - color.y) / spread
        }
        return Tone(hue: sixth * 60, saturation: spread / value, value: value)
    }

    static func channels(_ tone: Tone) -> SIMD3<Double> {
        let parts = [5.0, 3, 1].map { start in
            let place = start + tone.hue / 60
            let turn = place - (place / 6).rounded(.down) * 6
            return tone.value * (1 - tone.saturation * max(0, min(turn, 4 - turn, 1)))
        }
        return SIMD3(parts[0], parts[1], parts[2])
    }

    static func turn(_ hue: Double, toward targets: [Double], by limit: Double) -> Double {
        let ways = targets.map { ($0 - hue).remainder(dividingBy: 360) }
        let nearest = ways.reduce(.infinity) { abs($1) < abs($0) ? $1 : $0 }
        return hue + max(-limit, min(limit, nearest))
    }
}

struct LineWave {
    static let latitudeScale = cos(36 * Double.pi / 180)
    static let lightest = kilometers(CLLocationCoordinate2D(latitude: 34.9858, longitude: 135.7588))
    static let steps = 4.0

    let halfKilometers: Double

    static func fitting(_ detail: LineDetail) -> LineWave? {
        switch detail {
        case .near: LineWave(halfKilometers: 6)
        case .close: LineWave(halfKilometers: 40)
        case .overview: nil
        }
    }

    func share(at place: SIMD2<Double>) -> Double {
        let turn = (place - Self.lightest) * (Double.pi / halfKilometers)
        return 0.5 - 0.5 * cos(turn.x) * cos(turn.y)
    }

    static func kilometers(_ place: CLLocationCoordinate2D) -> SIMD2<Double> {
        SIMD2(place.longitude * latitudeScale, place.latitude) * (TraceGeometry.metersPerDegree / 1000)
    }

    func stops(along track: [CLLocationCoordinate2D], tint: LineTint) -> [Gradient.Stop] {
        stops(along: track, tone: tint.color)
    }

    func stops(along track: [CLLocationCoordinate2D], tone: (Double) -> Color) -> [Gradient.Stop] {
        guard track.count > 1 else { return [] }
        let points = track.map(Self.kilometers)
        let along = LaneSpread.distances(points)
        let total = along[along.count - 1]
        guard total > 0 else { return [] }
        let count = max(1, (total / halfKilometers * Self.steps).rounded(.up))
        let cuts = stride(from: 0, through: count, by: 1).map { $0 / count * total }
        let places = LaneSpread.blend(cuts, along: along) { points[$0] + (points[$0 + 1] - points[$0]) * $1 }
        return zip(cuts, places).map { cut, place in
            Gradient.Stop(color: tone(share(at: place)), location: cut / total)
        }
    }
}
