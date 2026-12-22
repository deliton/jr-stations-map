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
    struct Streak {
        let offset: Double
        let width: Double
        let opacity: Double
        let dashes: [Double]
        let seconds: Double
        let delay: Double

        var pattern: [Double] { dashes.map { $0 * ShinkansenLook.unit } }
        var period: Double { pattern.reduce(0, +) }
    }

    struct Beam {
        let color: ColorResource
        let stroke: SoftStroke
        let length: Double
        let isGlow: Bool

        var reach: Double { length * ShinkansenLook.unit }
    }

    static let unit = 0.4133
    static let core = 4.0
    static let casing = 9.0
    static let glow = SoftStroke.blurred(width: 16, blur: 5, opacity: 0.55, steps: 3)

    static let wind = [
        Streak(offset: 7.5, width: 1.6, opacity: 0.8, dashes: [70, 130, 30, 170], seconds: 0.8, delay: 0),
        Streak(offset: 12.5, width: 1.2, opacity: 0.55, dashes: [40, 190, 90, 150], seconds: 1.1, delay: 0.4),
        Streak(offset: 17, width: 1, opacity: 0.35, dashes: [25, 140, 55, 230], seconds: 1.5, delay: 0.9),
    ]

    static let beams =
        glowing(.shinkansenBeam, width: 7, opacity: 0.2, length: 260)
        + glowing(.shinkansenBright, width: 5, opacity: 0.4, length: 150)
        + [
            Beam(
                color: .shinkansenHead, stroke: SoftStroke(width: 3.5, opacity: 0.8), length: 70, isGlow: false),
            Beam(color: .onColored, stroke: SoftStroke(width: 3.4, opacity: 1), length: 18, isGlow: false),
        ]

    static let runSeconds = 2.2
    static let runShare = 0.62
    static let runDelays = [0, 1.1]

    private static func glowing(_ color: ColorResource, width: Double, opacity: Double, length: Double) -> [Beam] {
        SoftStroke.blurred(width: width, blur: 2.2, opacity: opacity, steps: 2).map {
            Beam(color: color, stroke: $0, length: length, isGlow: true)
        }
    }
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
