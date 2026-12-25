import SwiftUI

struct StationDot: View {
    nonisolated static let interchange = Color(.inkSurface)

    let color: Color
    var diameter = Size.stationDot

    var body: some View {
        Circle()
            .fill(Color(.onColored))
            .overlay(Circle().strokeBorder(color, lineWidth: 4 * diameter / Size.stationDot))
            .frame(width: diameter, height: diameter)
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
    static let ring: CGFloat = 4.25
    static let iconSize: CGFloat = 24

    let lines: [RailLine]
    @Environment(\.locale) private var locale

    var body: some View {
        Circle()
            .fill(AngularGradient(stops: Self.ringStops(for: lines), center: .center, angle: .degrees(-90)))
            .overlay {
                JRIcon(resource: .train, size: Self.iconSize)
                    .foregroundStyle(Color(.onDark))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.inkSurface), in: Circle())
                    .overlay(Circle().strokeBorder(Color(.onColored), lineWidth: 2.5))
                    .padding(Self.ring)
            }
            .frame(width: Size.hub, height: Size.hub)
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
        let colors = lines.map { $0.isShinkansen ? Color(.onColored) : $0.color }.filter { seen.insert($0).inserted }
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
    nonisolated static let height: CGFloat = 20
    nonisolated static let longest = 34

    let name: LocalizedText
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.pt3) {
            Text(name.resolved(for: locale))
                .jrTextStyle(.smallLabel)
            if Self.showsBoth(name) {
                Text(name.counterpart(for: locale))
                    .jrTextStyle(.jpLabel)
            }
        }
        .fixedSize()
        .foregroundStyle(Color(.onColored))
        .padding(.horizontal, Space.pt6)
        .frame(height: Self.height)
        .background {
            RoundedRectangle(cornerRadius: Radius.pt6, style: .continuous)
                .fill(Color(.inkSurface).opacity(0.9))
                .strokeBorder(Color(.onColored), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }

    nonisolated static func width(of name: LocalizedText) -> CGFloat {
        let japanese = CGFloat(name.japanese.count) * 11
        let english = CGFloat(name.english.count) * 6.5
        return (showsBoth(name) ? japanese + english : max(japanese, english)) + 15
    }

    nonisolated static func showsBoth(_ name: LocalizedText) -> Bool {
        name.japanese.count + name.english.count <= longest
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
