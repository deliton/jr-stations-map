import SwiftUI

extension LineColor {
    static let mapBackground = SRGB(hex: 0x0E1626)
    static let mapContrast = 3.0
    static let mapSteps = 40
    static let beadContrast = 1.7

    static func onMap(_ hex: String?) -> Color {
        guard let color = SRGB(hex: hex) else { return fallback }
        return readable(color).color
    }

    static func beadOnMap(_ hex: String?) -> Color {
        guard let color = SRGB(hex: hex) else { return .white }
        return readable(color).contrast(with: .white) < beadContrast ? mapBackground.color : .white
    }

    static func readable(_ color: SRGB) -> SRGB {
        let mixes = (0...mapSteps).map { color.mixed(with: .white, amount: Double($0) / Double(mapSteps)) }
        let tooDark = mixes.prefix { $0.contrast(with: mapBackground) < mapContrast }.count
        return mixes[min(tooDark, mapSteps)]
    }
}
