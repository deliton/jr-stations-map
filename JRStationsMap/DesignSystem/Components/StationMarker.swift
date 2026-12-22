import SwiftUI

struct StationDot: View {
    nonisolated static let interchange = Color(.inkSurface)

    let color: Color

    var body: some View {
        Circle()
            .fill(Color(.onColored))
            .overlay(Circle().strokeBorder(color, lineWidth: 4))
            .frame(width: Size.stationDot, height: Size.stationDot)
            .accessibilityHidden(true)
    }
}

struct StationDotLabel: View {
    let line: RailLine
    let name: LocalizedText
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: Space.pt8) {
            StationDot(color: line.color)
            Text(name.resolved(for: locale))
                .jrTextStyle(.smallLabel)
                .foregroundStyle(Color(.mapLabel))
        }
        .accessibilityElement(children: .combine)
    }
}

struct InterchangeHub: View {
    let lines: [RailLine]
    @Environment(\.locale) private var locale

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
            .accessibilityLabel(Text("乗り換え：\(lineNames, format: Self.namesStyle)"))
    }

    private var lineNames: [String] {
        lines.map { $0.name.resolved(for: locale) }
    }

    static var namesStyle: ListFormatStyle<StringStyle, [String]> {
        .list(type: .and)
    }

    static func ringColors(for lines: [RailLine]) -> [Color] {
        var seen = Set<Color>()
        let colors = lines.map(\.color).filter { seen.insert($0).inserted }
        return colors.isEmpty ? [LineColor.fallback] : colors
    }

    static func ringStops(for lines: [RailLine]) -> [Gradient.Stop] {
        let colors = ringColors(for: lines)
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
    let name: LocalizedText
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.pt6) {
            Text(name.resolved(for: locale))
                .jrTextStyle(.mapStation)
            Text(name.counterpart(for: locale))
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
            StationDotLabel(line: .kyoto, name: LocalizedText(japanese: "東福寺", english: "Tōfukuji"))
            HStack(spacing: Space.pt10) {
                StationDot(color: RailLine.biwako.color)
                StationDot(color: RailLine.sagano.color)
                StationDot(color: RailLine.nara.color)
                StationDot(color: StationDot.interchange)
            }
        }
    }
}

#Preview("StationMarker · Interchange", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        HStack(spacing: Space.pt10) {
            InterchangeHub(lines: [.kyoto, .biwako, .sagano, .nara])
            StationHubLabel(name: LocalizedText(japanese: "京都", english: "Kyoto"))
        }
    }
}
