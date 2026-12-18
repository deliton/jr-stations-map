import SwiftUI

enum JRPalette {
    static let canvas = JRColorToken(name: "canvas", hex: 0xF4F6FB)
    static let surface = JRColorToken(name: "surface", hex: 0xFFFFFF)
    static let surfaceMuted = JRColorToken(name: "surfaceMuted", hex: 0xEEF1F6)
    static let track = JRColorToken(name: "track", hex: 0xE3E8F1)
    static let divider = JRColorToken(name: "divider", hex: 0xE8ECF3)
    static let grabber = JRColorToken(name: "grabber", hex: 0xC9CFDA)
    static let spinnerTrack = JRColorToken(name: "spinnerTrack", hex: 0xC9D6F0)

    static let ink = JRColorToken(name: "ink", hex: 0x0B1220)
    static let night = JRColorToken(name: "night", hex: 0x070C16)
    static let darkControl = JRColorToken(name: "darkControl", hex: 0x1C2740)
    static let darkOutline = JRColorToken(name: "darkOutline", hex: 0x34425E)
    static let mapLand = JRColorToken(name: "mapLand", hex: 0x0E1626)
    static let mapBlock = JRColorToken(name: "mapBlock", hex: 0x121C30)
    static let mapRoad = JRColorToken(name: "mapRoad", hex: 0x1C2842)
    static let mapWater = JRColorToken(name: "mapWater", hex: 0x173A60)
    static let mapPark = JRColorToken(name: "mapPark", hex: 0x12291F)

    static let textBody = JRColorToken(name: "textBody", hex: 0x2A3347)
    static let textStrong = JRColorToken(name: "textStrong", hex: 0x3B4559)
    static let textMuted = JRColorToken(name: "textMuted", hex: 0x5A6478)
    static let textTertiary = JRColorToken(name: "textTertiary", hex: 0x9AA3B5)
    static let onDark = JRColorToken(name: "onDark", hex: 0xF4F6FB)
    static let onDarkLabel = JRColorToken(name: "onDarkLabel", hex: 0xDCE3F0)
    static let onDarkBody = JRColorToken(name: "onDarkBody", hex: 0xD5DBE7)
    static let onDarkSecondary = JRColorToken(name: "onDarkSecondary", hex: 0xC2CADA)
    static let onDarkMuted = JRColorToken(name: "onDarkMuted", hex: 0xAEB8CC)

    static let accentBlue = JRColorToken(name: "accentBlue", hex: 0x2F80FF)
    static let accentRed = JRColorToken(name: "accentRed", hex: 0xC8361C)
    static let heritage = JRColorToken(name: "heritage", hex: 0xFF5A3C)
    static let heritageSoft = JRColorToken(name: "heritageSoft", hex: 0xFF8A70)
    static let sights = JRColorToken(name: "sights", hex: 0xF5A524)

    static let scrim = ink.withOpacity(0.82)
    static let scrimSoft = ink.withOpacity(0.7)
    static let shadow = JRColorToken(name: "shadow", hex: 0x000000)
    static let clear = JRColorToken(name: "clear", hex: 0x000000, opacity: 0)

    static let lightSurfaces = [canvas, surface, surfaceMuted, track, divider, grabber, spinnerTrack]
    static let darkSurfaces = [ink, night, darkControl, darkOutline, mapLand, mapBlock, mapRoad, mapWater, mapPark]
    static let content = [
        textBody, textStrong, textMuted, textTertiary, onDark, onDarkLabel, onDarkBody, onDarkSecondary, onDarkMuted,
    ]
    static let accents = [accentBlue, accentRed, heritage, heritageSoft, sights]
    static let overlays = [scrim, scrimSoft, shadow, clear]
}
