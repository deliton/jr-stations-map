import SwiftUI

struct JRShadow {
    let color: Color
    let blur: CGFloat
    let offsetY: CGFloat

    static let pin = JRShadow(color: .black.opacity(0.45), blur: 8, offsetY: 4)
    static let pinOnCanvas = JRShadow(color: pin.color, blur: 2 * pin.blur, offsetY: pin.offsetY)
    static let callout = JRShadow(color: .black.opacity(0.5), blur: 24, offsetY: 8)
    static let hub = JRShadow(color: .black.opacity(0.5), blur: 14, offsetY: 6)
    static let now = JRShadow(color: Color(.lineKyotoEnd).opacity(0.45), blur: 12, offsetY: 4)
    static let timeline = JRShadow(color: Color(.timelineGlow), blur: 12, offsetY: 0)
}

extension View {
    func jrShadow(_ shadow: JRShadow) -> some View {
        self.shadow(color: shadow.color, radius: shadow.blur / 2, x: 0, y: shadow.offsetY)
    }
}
