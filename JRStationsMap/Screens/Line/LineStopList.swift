import SwiftUI

struct LineStopList: View {
    let group: LineStopGroup
    let profile: LineProfile
    let onOpen: (Route) -> Void
    @Environment(\.locale) private var locale

    private var color: Color {
        RailLine(profile.line).color
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt8) {
            if let title {
                Text(title)
                    .jrTextStyle(.eyebrow)
                    .textCase(.uppercase)
                    .foregroundStyle(Color(.textSecondary))
                    .padding(.horizontal, Space.pt4)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("line.group.title.\(group.id)")
            }
            LazyVStack(spacing: 0) {
                ForEach(Array(group.stops.enumerated()), id: \.element.id) { index, stop in
                    LineStopRow(
                        stop: stop,
                        color: color,
                        position: LineStopPosition(index: index, count: group.stops.count),
                        onOpen: onOpen
                    )
                }
            }
            .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        }
    }

    private var title: Text? {
        guard LineLayout.groups(of: profile).count > 1 else { return nil }
        switch group.kind {
        case .main:
            return Text("本線")
        case .branch(let junction?):
            return Text("\(junction.resolved(for: locale))から分岐")
        case .branch(nil):
            return Text("支線")
        case .part(let number):
            return Text("区間\(number)")
        }
    }
}

struct LineStopPosition: Equatable {
    let isFirst: Bool
    let isLast: Bool

    init(index: Int, count: Int) {
        isFirst = index == 0
        isLast = index == count - 1
    }
}

struct LineStopRow: View {
    let stop: LineStop
    let color: Color
    let position: LineStopPosition
    let onOpen: (Route) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: select) {
            HStack(spacing: Space.pt12) {
                LineRail(color: color, position: position)
                VStack(alignment: .leading, spacing: Space.pt2) {
                    Text(stop.station.name.resolved(for: locale))
                        .jrTextStyle(.resultName)
                        .foregroundStyle(Color(.ink))
                    Text(stop.station.name.counterpart(for: locale))
                        .jrTextStyle(.jpCaption)
                        .foregroundStyle(Color(.textSecondary))
                }
                .padding(.vertical, Space.pt10)
                Spacer(minLength: 0)
                if let number = LineLayout.number(stop.code) {
                    StationNumberMark(number: number, color: color)
                }
            }
            .padding(.horizontal, Space.pt16)
            .frame(minHeight: 56)
            .fixedSize(horizontal: false, vertical: true)
            .contentShape(Rectangle())
        }
        .buttonStyle(SearchRowStyle())
        .accessibilityIdentifier("line.stop.\(stop.station.id)")
    }

    func select() {
        onOpen(.station(stop.station.id))
    }
}

struct LineRail: View {
    let color: Color
    let position: LineStopPosition

    var body: some View {
        VStack(spacing: 0) {
            segment(hidden: position.isFirst)
            Circle()
                .fill(Color(.surface))
                .overlay { Circle().strokeBorder(color, lineWidth: 4) }
                .frame(width: dotSize, height: dotSize)
            segment(hidden: position.isLast)
        }
        .frame(width: 20)
        .accessibilityHidden(true)
    }

    private var dotSize: CGFloat {
        position.isFirst || position.isLast ? 20 : 16
    }

    private func segment(hidden: Bool) -> some View {
        Rectangle()
            .fill(hidden ? Color.clear : color)
            .frame(width: 6)
            .frame(maxHeight: .infinity)
    }
}

struct StationNumberMark: View {
    let number: String
    let color: Color

    var body: some View {
        Text(verbatim: number)
            .jrTextStyle(.captionStrong)
            .monospacedDigit()
            .foregroundStyle(Color(.ink))
            .padding(.vertical, Space.pt3)
            .padding(.horizontal, Space.pt6)
            .background(Color(.surface), in: shape)
            .overlay { shape.strokeBorder(color, lineWidth: 2) }
            .accessibilityLabel(Text(verbatim: number))
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt6, style: .continuous)
    }
}
