import SwiftUI

struct JRColorToken: ShapeStyle, Identifiable, Hashable {
    let name: String
    let hex: UInt32
    var opacity: Double = 1

    var id: String { name }

    var red: Double { Double((hex >> 16) & 0xFF) / 255 }
    var green: Double { Double((hex >> 8) & 0xFF) / 255 }
    var blue: Double { Double(hex & 0xFF) / 255 }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }

    var hexString: String {
        String(format: "#%06X", hex)
    }

    func withOpacity(_ value: Double) -> JRColorToken {
        JRColorToken(name: "\(name) \(Int((value * 100).rounded()))%", hex: hex, opacity: value)
    }

    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        color.resolve(in: environment)
    }
}
