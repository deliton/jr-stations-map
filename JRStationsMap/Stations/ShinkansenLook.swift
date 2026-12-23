import SwiftUI

struct SoftStroke: Equatable {
    let width: Double
    let opacity: Double

    static func normal(_ value: Double) -> Double {
        0.5 * erfc(-value / 2.0.squareRoot())
    }

    static func blurred(width: Double, blur: Double, opacity: Double, steps: Int) -> [SoftStroke] {
        let reach = width / 2 + 2 * blur
        var covered = 0.0
        return (0..<steps).map { step in
            let middle = reach * (1 - (Double(step) + 0.5) / Double(steps))
            let strength = normal((middle + width / 2) / blur) - normal((middle - width / 2) / blur)
            let added = 1 - (1 - opacity * strength) / (1 - covered)
            covered = opacity * strength
            return SoftStroke(width: 2 * reach * (1 - Double(step) / Double(steps)), opacity: added)
        }
    }
}

enum ShinkansenLook {
    static let unit = 0.4133
    static let core = 4.0
    static let casing = 9.0
    static let glow = SoftStroke.blurred(width: 16, blur: 5, opacity: 0.55, steps: 3)
}

enum ShinkansenWind {
    static let offset = 7.5
    static let width = 1.1
    static let opacity = 0.7
    static let dashes = [70.0, 210, 30, 210]
    static let seconds = 1.4
    static let pattern = dashes.map { $0 * ShinkansenLook.unit }
    static let period = pattern.reduce(0, +)
}

enum ShinkansenSilver {
    static let dull = SIMD4(127.0, 166, 232, 128) / 255.0
    static let silver = SIMD4(220.0, 235, 255, 255) / 255.0
    static let white = SIMD4(repeating: 1.0)
    static let casing = SIMD3(11.0, 18, 32) / 255.0
    static let turn = 0.55
    static let color = tone(turn)

    static func shade(_ share: Double) -> Color {
        tone(1 - share)
    }

    static func tone(_ share: Double) -> Color {
        let mixed = channels(min(1, max(0, share)))
        return Color(red: mixed.x, green: mixed.y, blue: mixed.z, opacity: mixed.w)
    }

    static func onCasing(_ share: Double) -> SIMD3<Double> {
        let mixed = channels(share)
        return SIMD3(mixed.x, mixed.y, mixed.z) * mixed.w + casing * (1 - mixed.w)
    }

    static func channels(_ share: Double) -> SIMD4<Double> {
        share < turn
            ? dull + (silver - dull) * (share / turn)
            : silver + (white - silver) * ((share - turn) / (1 - turn))
    }
}
