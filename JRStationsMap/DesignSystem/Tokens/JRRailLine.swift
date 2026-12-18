import SwiftUI

struct JRRailLine: Identifiable, Hashable {
    let id: String
    let name: String
    let japaneseName: String
    let tint: JRColorToken
    var gradientStops: [JRColorToken] = []
    var isHighSpeed = false
    var onTint = JRPalette.surface

    var gradient: LinearGradient {
        LinearGradient(
            colors: (gradientStops.isEmpty ? [tint, tint] : gradientStops).map(\.color),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static let kyoto = JRRailLine(
        id: "kyoto",
        name: "Kyoto Line",
        japaneseName: "JR京都線",
        tint: JRColorToken(name: "kyotoLine", hex: 0x1E88FF),
        gradientStops: [
            JRColorToken(name: "kyotoLight", hex: 0x3AA8FF),
            JRColorToken(name: "kyotoDeep", hex: 0x1457E0),
        ]
    )
    static let biwako = JRRailLine(
        id: "biwako",
        name: "Biwako Line",
        japaneseName: "琵琶湖線",
        tint: JRColorToken(name: "biwakoLine", hex: 0x0FA394)
    )
    static let sagano = JRRailLine(
        id: "sagano",
        name: "Sagano Line",
        japaneseName: "嵯峨野線",
        tint: JRColorToken(name: "saganoLine", hex: 0xB04ADB),
        gradientStops: [
            JRColorToken(name: "saganoLight", hex: 0xC964F0),
            JRColorToken(name: "saganoDeep", hex: 0x7B2CC9),
        ]
    )
    static let nara = JRRailLine(
        id: "nara",
        name: "Nara Line",
        japaneseName: "奈良線",
        tint: JRColorToken(name: "naraLine", hex: 0xE8452C),
        gradientStops: [
            JRColorToken(name: "naraLight", hex: 0xFF7A3D),
            JRColorToken(name: "naraDeep", hex: 0xD3222E),
        ]
    )
    static let tokaidoShinkansen = JRRailLine(
        id: "tokaidoShinkansen",
        name: "Tōkaidō Shinkansen",
        japaneseName: "東海道新幹線",
        tint: JRPalette.ink,
        isHighSpeed: true
    )
    static let gakkentoshi = JRRailLine(
        id: "gakkentoshi",
        name: "Gakkentoshi Line",
        japaneseName: "学研都市線",
        tint: JRColorToken(name: "gakkentoshiLine", hex: 0xF5A524),
        onTint: JRPalette.ink
    )

    static let all = [kyoto, biwako, sagano, nara, tokaidoShinkansen, gakkentoshi]
}
