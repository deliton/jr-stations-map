import SwiftUI

struct StationDot: View {
    let line: RailLine

    var body: some View {
        Circle()
            .fill(Color(.onColored))
            .overlay(Circle().strokeBorder(Color(line.color), lineWidth: 4))
            .frame(width: Size.stationDot, height: Size.stationDot)
            .accessibilityHidden(true)
    }
}

struct StationDotLabel: View {
    let line: RailLine
    let name: String

    var body: some View {
        HStack(spacing: Space.pt8) {
            StationDot(line: line)
            Text(name)
                .jrTextStyle(.smallLabel)
                .foregroundStyle(Color(.mapLabel))
        }
        .accessibilityElement(children: .combine)
    }
}

struct InterchangeHub: View {
    let lines: [RailLine]

    var body: some View {
        Circle()
            .fill(AngularGradient(stops: Self.ringStops(for: lines), center: .center, angle: .degrees(-126)))
            .overlay {
                JRIcon(resource: .train, size: Size.iconLG)
                    .foregroundStyle(Color(.onDark))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.inkSurface), in: Circle())
                    .overlay(Circle().strokeBorder(Color(.onColored), lineWidth: 2.5))
                    .padding(Space.pt4)
            }
            .frame(width: Size.hub, height: Size.hub)
            .background(Circle().fill(Color(.inkSurface)).padding(-3))
            .jrShadow(.hub)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Interchange: " + lines.map(\.name).joined(separator: ", "))
    }

    static func ringStops(for lines: [RailLine]) -> [Gradient.Stop] {
        let colors = lines.map { Color($0.color) } + [Color(.onColored)]
        let share = 1 / CGFloat(colors.count)
        return colors.enumerated().flatMap { index, color in
            [
                Gradient.Stop(color: color, location: CGFloat(index) * share),
                Gradient.Stop(color: color, location: CGFloat(index + 1) * share),
            ]
        }
    }
}

struct StationHubLabel: View {
    let name: String
    let kanji: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.pt6) {
            Text(name)
                .jrTextStyle(.mapStation)
            Text(kanji)
                .jrTextStyle(.jpLabel)
        }
        .foregroundStyle(Color(.onFloating))
        .padding(.vertical, Space.pt3)
        .padding(.horizontal, Space.pt8)
        .background(Color(.floating), in: RoundedRectangle(cornerRadius: Radius.pt6, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview("StationMarker · Stations", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        HStack(spacing: Space.pt28) {
            StationDotLabel(line: .kyoto, name: "Tōfukuji")
            HStack(spacing: Space.pt10) {
                StationDot(line: .biwako)
                StationDot(line: .sagano)
                StationDot(line: .nara)
            }
        }
    }
}

#Preview("StationMarker · Interchange", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        HStack(spacing: Space.pt10) {
            InterchangeHub(lines: [.kyoto, .biwako, .sagano, .nara])
            StationHubLabel(name: "Kyoto", kanji: "京都")
        }
    }
}
