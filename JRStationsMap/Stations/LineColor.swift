import SwiftUI

enum LineColor {
    static let fallback = Color(red: 0.45, green: 0.47, blue: 0.5)

    static func color(_ hex: String?) -> Color {
        guard let hex, hex.count == 6, let value = Int(hex, radix: 16) else { return fallback }
        return Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
