import SwiftUI

struct JRShadow: Identifiable, Hashable {
    let name: String
    let tint: JRColorToken
    let blur: CGFloat
    let offsetY: CGFloat

    var id: String { name }

    static let marker = JRShadow(name: "marker", tint: JRPalette.shadow.withOpacity(0.45), blur: 8, offsetY: 4)
    static let callout = JRShadow(name: "callout", tint: JRPalette.shadow.withOpacity(0.5), blur: 24, offsetY: 8)
    static let hub = JRShadow(name: "hub", tint: JRPalette.shadow.withOpacity(0.5), blur: 14, offsetY: 6)
    static let glow = JRShadow(
        name: "glow",
        tint: JRColorToken(name: "nowGlow", hex: 0x1457E0, opacity: 0.45),
        blur: 12,
        offsetY: 4
    )

    static let all = [marker, callout, hub, glow]
}

extension View {
    func jrShadow(_ shadow: JRShadow) -> some View {
        self.shadow(color: shadow.tint.color, radius: shadow.blur / 2, x: 0, y: shadow.offsetY)
    }
}
