import SwiftUI

extension LineColor {
    static let mapBackground = SRGB(hex: 0x0E1626)
    static let mapContrast = 3.0
    static let mapSteps = 40

    static func onMap(_ hex: String?) -> Color {
        guard let color = SRGB(hex: hex) else { return fallback }
        return readable(color).color
    }

    static func readable(_ color: SRGB) -> SRGB {
        (0...mapSteps)
            .map { color.mixed(with: .white, amount: Double($0) / Double(mapSteps)) }
            .first { $0.contrast(with: mapBackground) >= mapContrast } ?? .white
    }
}
