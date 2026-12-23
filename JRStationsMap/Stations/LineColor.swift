import SwiftUI

enum LineColor {
    static let fallbackRGB = SRGB(red: 0.45, green: 0.47, blue: 0.5)
    static let fallback = fallbackRGB.color

    static func rgb(_ hex: String?) -> SRGB {
        SRGB(hex: hex) ?? fallbackRGB
    }

    static func color(_ hex: String?) -> Color {
        rgb(hex).color
    }

    static func swatch(_ hex: String?) -> LineSwatch {
        LineSwatch(rgb(hex))
    }

    static func tint(_ hex: String?) -> LineTint {
        LineTint(rgb(hex))
    }
}
