import SwiftUI

enum JRPinSize: String, CaseIterable, Identifiable {
    case small
    case large

    var id: String { rawValue }

    var diameter: CGFloat { self == .large ? JRSize.pinLarge : JRSize.pinSmall }
    var tail: CGSize { self == .large ? CGSize(width: 8, height: 8) : CGSize(width: 6, height: 6) }
}

struct JRPinTail: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct JRPlacePin: View {
    let category: JRPlaceCategory
    var size = JRPinSize.large

    var body: some View {
        VStack(spacing: -1) {
            JRIconView(icon: category.icon, size: size.diameter * 0.5)
                .foregroundStyle(category.foreground)
                .frame(width: size.diameter, height: size.diameter)
                .background(category.tint, in: .circle)
                .overlay {
                    Circle().strokeBorder(JRPalette.surface, lineWidth: JRStroke.marker)
                }
            JRPinTail()
                .fill(JRPalette.surface)
                .frame(width: size.tail.width, height: size.tail.height)
        }
        .jrShadow(.marker)
        .accessibilityElement()
        .accessibilityLabel(category.title)
    }
}

struct JRStationDot: View {
    let line: JRRailLine

    var body: some View {
        Circle()
            .fill(JRPalette.surface)
            .frame(width: JRSize.stationDot, height: JRSize.stationDot)
            .overlay {
                Circle().strokeBorder(line.tint, lineWidth: JRStroke.dot)
            }
            .accessibilityHidden(true)
    }
}

struct JRMapLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .jrTextStyle(.caption)
            .foregroundStyle(JRPalette.onDarkLabel)
            .shadow(color: JRPalette.ink.color, radius: 2)
    }
}

struct JRInterchangeMarker: View {
    let lines: [JRRailLine]

    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(colors: JRInterchangeMarker.colors(for: lines), center: .center))
                .overlay {
                    Circle().strokeBorder(JRPalette.ink, lineWidth: JRStroke.ring)
                }
            Circle()
                .fill(JRPalette.ink)
                .padding(JRSpacing.space12)
                .overlay {
                    Circle()
                        .strokeBorder(JRPalette.surface, lineWidth: JRStroke.marker)
                        .padding(JRSpacing.space12)
                }
        }
        .frame(width: JRSize.interchange, height: JRSize.interchange)
        .jrShadow(.hub)
        .accessibilityElement()
        .accessibilityLabel("Interchange: \(lines.map(\.name).joined(separator: ", "))")
    }

    static func colors(for lines: [JRRailLine]) -> [Color] {
        let tints = lines.map(\.tint.color)
        return tints.isEmpty ? [JRPalette.surface.color] : tints + [tints[0]]
    }
}

struct JRStationLabel: View {
    let name: String
    let japanese: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: JRSpacing.space6) {
            Text(name)
                .jrTextStyle(.markerLabel)
            Text(japanese)
                .jrTextStyle(.japaneseCaption)
                .environment(\.locale, Locale(identifier: "ja_JP"))
        }
        .foregroundStyle(JRPalette.ink)
        .padding(.horizontal, JRSpacing.space8)
        .padding(.vertical, 3)
        .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius6))
        .accessibilityElement(children: .combine)
    }
}

struct JRNumberBadge: View {
    let number: Int
    var tint = JRPalette.accentBlue

    var body: some View {
        Text("\(number)")
            .jrTextStyle(.markerNumber)
            .foregroundStyle(JRPalette.surface)
            .frame(minWidth: JRSpacing.space24, minHeight: JRSpacing.space24)
            .background(tint, in: .circle)
            .overlay {
                Circle().strokeBorder(JRPalette.surface, lineWidth: JRStroke.focus)
            }
    }
}

struct JRUserLocationMarker: View {
    var body: some View {
        ZStack {
            JRPulseRing(peakOpacity: 0.3, startScale: 0.4)
            Circle()
                .fill(JRPalette.accentBlue)
                .frame(width: JRSpacing.space16, height: JRSpacing.space16)
                .overlay {
                    Circle().strokeBorder(JRPalette.surface, lineWidth: JRStroke.ring)
                }
                .jrShadow(.marker)
        }
        .frame(width: 56, height: 56)
        .accessibilityElement()
        .accessibilityLabel("Your location")
    }
}

struct JRCalloutCard: View {
    let title: String
    let japanese: String
    let meta: String
    let category: JRPlaceCategory

    var body: some View {
        VStack(spacing: -1) {
            HStack(spacing: JRSpacing.space10) {
                JRIconTile(icon: category.icon, tint: category.tint, foreground: category.foreground, side: 32)
                VStack(alignment: .leading, spacing: JRSpacing.space2) {
                    HStack(alignment: .firstTextBaseline, spacing: JRSpacing.space6) {
                        Text(title)
                            .jrTextStyle(.cardTitle)
                            .foregroundStyle(JRPalette.surface)
                        Text(japanese)
                            .jrTextStyle(.japaneseMeta)
                            .foregroundStyle(JRPalette.onDarkMuted)
                    }
                    HStack(spacing: JRSpacing.space6) {
                        Circle().fill(category.tint).frame(width: JRSpacing.space8, height: JRSpacing.space8)
                        Text(meta)
                            .jrTextStyle(.meta)
                            .foregroundStyle(JRPalette.onDarkSecondary)
                    }
                }
            }
            .padding(JRSpacing.space10)
            .background(JRPalette.ink, in: .rect(cornerRadius: JRRadius.radius14))
            .overlay {
                RoundedRectangle(cornerRadius: JRRadius.radius14)
                    .strokeBorder(category.tint, lineWidth: JRStroke.outline)
            }
            JRPinTail()
                .fill(JRPalette.ink)
                .frame(width: 14, height: 8)
        }
        .jrShadow(.callout)
        .accessibilityElement(children: .combine)
    }
}

struct JRMapBackdrop: View {
    var body: some View {
        ZStack {
            JRPalette.mapLand.color
            RoundedRectangle(cornerRadius: JRRadius.radius24)
                .fill(JRPalette.mapBlock)
                .padding(JRSpacing.space24)
            Ellipse()
                .fill(JRPalette.mapPark)
                .frame(width: 120, height: 80)
                .offset(x: -70, y: -40)
            Capsule()
                .fill(JRPalette.mapWater)
                .frame(width: 26)
                .rotationEffect(.degrees(18))
                .offset(x: 90)
            Rectangle()
                .fill(JRPalette.mapRoad)
                .frame(height: JRSpacing.space6)
                .rotationEffect(.degrees(-12))
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

#Preview {
    ZStack {
        JRMapBackdrop()
        VStack(spacing: 16) {
            JRPlacePin(category: .temple)
            JRInterchangeMarker(lines: [.kyoto, .sagano, .nara])
            JRStationLabel(name: "Kyoto", japanese: "京都")
            JRUserLocationMarker()
            JRCalloutCard(title: "Tō-ji", japanese: "東寺", meta: "Temple · 15 min", category: .temple)
        }
    }
}
