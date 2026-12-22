import SwiftUI

enum LineColor {
    static let fallbackChannels = SIMD3(0.45, 0.47, 0.5)
    static let fallback = Color(red: fallbackChannels.x, green: fallbackChannels.y, blue: fallbackChannels.z)

    static func color(_ hex: String?) -> Color {
        guard let parts = channels(hex) else { return fallback }
        return Color(red: parts.x, green: parts.y, blue: parts.z)
    }

    static func tint(_ hex: String?) -> LineTint {
        LineTint(channels(hex) ?? fallbackChannels)
    }

    static func channels(_ hex: String?) -> SIMD3<Double>? {
        guard let hex, hex.count == 6, let value = Int(hex, radix: 16) else { return nil }
        return SIMD3(Double((value >> 16) & 0xFF), Double((value >> 8) & 0xFF), Double(value & 0xFF)) / 255
    }
}
