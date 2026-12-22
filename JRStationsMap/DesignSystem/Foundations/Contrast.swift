import SwiftUI

struct SRGB: Hashable {
    static let white = SRGB(red: 1, green: 1, blue: 1)
    static let ink = SRGB(hex: 0x0B1220)

    let red: Double
    let green: Double
    let blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    init(hex value: Int) {
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    init?(hex text: String?) {
        guard let text, text.count == 6, let value = Int(text, radix: 16) else { return nil }
        self.init(hex: value)
    }

    var color: Color { Color(red: red, green: green, blue: blue) }

    var luminance: Double {
        0.2126 * Self.linear(red) + 0.7152 * Self.linear(green) + 0.0722 * Self.linear(blue)
    }

    func contrast(with other: SRGB) -> Double {
        let lighter = max(luminance, other.luminance)
        let darker = min(luminance, other.luminance)
        return (lighter + 0.05) / (darker + 0.05)
    }

    func mixed(with other: SRGB, amount: Double) -> SRGB {
        SRGB(
            red: red + (other.red - red) * amount,
            green: green + (other.green - green) * amount,
            blue: blue + (other.blue - blue) * amount
        )
    }

    private static func linear(_ channel: Double) -> Double {
        channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
    }
}

enum Contrast {
    static let text = 4.5
}

struct LineSwatch: Hashable {
    let fill: SRGB
    let label: SRGB

    static let mixSteps = 20
    static let closeMix = 6

    init(_ color: SRGB) {
        if let close = Self.darkened(color) {
            self.init(fill: close, label: .white)
        } else {
            self.init(fill: color, label: .ink)
        }
    }

    private init(fill: SRGB, label: SRGB) {
        self.fill = fill
        self.label = label
    }

    static func darkened(_ color: SRGB) -> SRGB? {
        (0...closeMix)
            .map { color.mixed(with: .ink, amount: Double($0) / Double(mixSteps)) }
            .first { SRGB.white.contrast(with: $0) >= Contrast.text }
    }
}
